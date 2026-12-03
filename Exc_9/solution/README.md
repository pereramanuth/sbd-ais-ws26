
# Exercise 9: The dashboard, on demand

 

## 1. Design

 
There is one table, `logs`, which holds the raw records.
 

| Panel                                                                                                                                                                                                                                                                                                                   | Main work              | Where it happens                                         | Pinot features                                                                                             |
| ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------- | -------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| Crash report                                                                                                                                                                                                                                                                                                            | finding severe crashes | when a record arrives                                    | ingestion transforms (`severe_crash`, `interval_start`), star-tree, inverted index on `severe_crash` |
| Error rate                                                                                                                                                                                                                                                                                                              | counting all records   | when a record arrives, added up when a segment is sealed | ingestion transform (`interval_start`), star-tree                                                        |
|                                                                                                                                                                                                                                                                                                                         |                        |                                                          |                                                                                                            |
| The text is matched once per record instead of on every refresh. The star-tree turns many records into few precomputed counts. Consuming segments have no star-tree yet, so they are still processed at query time.                                                                                                     |                        |                                                          |                                                                                                            |
|                                                                                                                                                                                                                                                                                                                         |                        |                                                          |                                                                                                            |
| **Rejected alternative:** only inverted and text indexes on the raw records. An index helps the crash report find rows, but the error rate has no filter and would still read every record. With more than 2,000,000 records it cannot stay below 1,000,000 per query. This is an argument, I did not measure it. |                        |                                                          |                                                                                                            |
|                                                                                                                                                                                                                                                                                                                         |                        |                                                          |                                                                                                            |
| **Cost:** `logs` stores 2,120,000 rows in 446 MB of sealed segments. Pinot also has to run the transforms and build the inverted index and the star-tree.                                                                                                                                                       |                        |                                                          |                                                                                                            |
|                                                                                                                                                                                                                                                                                                                         |                        |                                                          |                                                                                                            |
| **New panel (crashes of any severity):** I would add a `crash` column with a new ingestion transform and add it to the star-tree dimensions. Records that were already read do not get the new value automatically, so the table has to be rebuilt from the topic (as long as Kafka still holds the records).   |                        |                                                          |                                                                                                            |
|                                                                                                                                                                                                                                                                                                                         |                        |                                                          |                                                                                                            |

## 2. Inside Pinot

 
![Query statistics](ui-stats.png)
![Query plan](ui-plan.png)
![Segment metadata](ui-segment.png)
 
**Less work:** the same error rate panel, compared in one run with `sql()`:
 

| Statistic                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        | Example query | My design |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------- | --------- |
| `numDocsScanned`                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | 2,120,000     | 120,210   |
| `numEntriesScannedInFilter`                                                                                                                                                                                                                                                                                                                                                                                                                                                                    | 0             | 0         |
| `numEntriesScannedPostFilter`                                                                                                                                                                                                                                                                                                                                                                                                                                                                  | 4,240,000     | 240,630   |
| `timeUsedMs` (single run)                                                                                                                                                                                                                                                                                                                                                                                                                                                                      | 2,478         | 372       |
|                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |               |           |
| My query reads about 17.6 times fewer records. The example query was run on my table: it groups by an expression on `timestamp`, so it cannot use the star-tree. The times are single runs and vary a lot on my laptop. The operator that does this is `FILTER_STARTREE_INDEX`, at the bottom of the plan shown for 20 of the 24 segments. `GROUP_BY` above it only adds up the precomputed `count__*` values. The other 4 segments are the consuming ones, which have no star-tree yet. |               |           |
|                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |               |           |
| **Offsets:** Pinot stores the Kafka start and end offsets in the metadata of each segment and uses no consumer group. The sealed segment `logs__0__0__20261203T0832Z` (status `DONE`, 100,000 records) has start offset 0 and end offset 100000. After a restart it continues after the last sealed segment and reads the consuming part again. This matches architecture B of Exercise 7: the stored data is the truth about how far reading got.                                     |               |           |
|                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |               |           |
| **Late records:** no interval is ever closed. Each query aggregates what Pinot holds at that moment, so a late record is counted in its interval by the next query. Compared with Exercise 8, every refresh computes the answer again, earlier results can still change, and no alerts are pushed.                                                                                                                                                                                         |               |           |
|                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |               |           |

## 3. Output of check_all

 
The FAST requirement is not met on my laptop: under load the p95 was 184 ms (crash report) and 123 ms (error rate), above the limit of 100 ms. The medians were 17 ms and 12 ms. My assumption is that the limited hardware (an older laptop) causes the slow answers, but I did not verify this. All other requirements are met.
 

```
THE CHECK: Pinot read the topic (2,000,000 records before the check) into logs in 76 s;
           then 120,000 live records in 60 s, 6,019 of them late (by up to 30 s),
           while 50 screens refreshed the dashboard every 5 s (10 refreshes/s, both panels).
THE TRUTH: counted over every live record written, late ones included, in 5 complete 10-second intervals:
           139 problems (crash report) and 15 rows (error rate).
 
FAST: each panel answers in at most 100 ms (p95), at 10 refreshes/s
  crash report: time per answer, 50 screens refreshing      p50 17 ms · p95 184 ms            NOT MET
    time per answer alone (one query, nothing else running) 97 ms
  error rate: time per answer, 50 screens refreshing        p50 12 ms · p95 123 ms            NOT MET
    time per answer alone (one query, nothing else running) 28 ms
 
SCALES: each panel touches at most 1,000,000 records per query (scanned to find the rows + read),
        so that it stays fast when the log grows
  crash report: records touched per query                   6,275                             MET
    values scanned to find the rows (filter)                0
    records read (the rows found)                           6,275
    values read to count them (aggregate)                   18,171
  error rate: records touched per query                     200,171                           MET
    values scanned to find the rows (filter)                0
    records read (the rows found)                           200,171
    values read to count them (aggregate)                   400,513
 
FRESH: a record counts on the dashboard at most 5 s after it was written (p95)
  delay until a live record counts (error rate)             p50 0.0 s · p95 0.1 s             MET
 
CORRECT: at least 99 % of the rows of each panel right, late records included
  crash report: rows right                                  139 of 139 (100.0 %)              MET
  error rate: rows right                                    15 of 15 (100.0 %)                MET
 
NEW QUESTIONS: answered from the table `logs` within 5 s, without changing any table
  what happened to one user? (their last 20 failures)       13 ms                             MET
  which IP addresses caused the most vulnerability alerts?  1,124 ms                          MET
 
COST: what the tables store
  logs: rows                                                2,120,000
  logs: size of its sealed segments                         446 MB
 
RESULT: NOT fast · scales · fresh · correct · new questions answered
```

 
