# Software Architecture for Big Data: Exercise 4

## Complete explanation of the homework and the provided solution

This exercise is about Docker, containerization, PostgreSQL databases, and deploying a Go application.

I already have an HTTP server written in Go from Exercise 3. In Exercise 4, the task is to make that application run inside a Docker container and connect it to a PostgreSQL database running in another Docker container.

The notes are in four parts:

1. What the homework is about
2. What exactly you are asked to do
3. How the provided solution works, file by file
4. How everything works together and fulfills the homework requirements

---

## PART 1: What is this homework about?

### 1. Understanding the application

Your project is called **Order System**.

It is a web application that allows users to view a menu of drinks and manage drink orders.

The application has three main components.

#### Component 1: Frontend

The frontend is the website that users see.

It is implemented in:

```
frontend/index.html
```

The website displays:

- A menu of available drinks.
- The total number of orders for each drink.
- A graph showing how orders increase over time.

For example, the menu might display:

| Drink  | Price |
|--------|-------|
| Coffee | €3.00 |
| Tea    | €2.50 |
| Cola   | €2.00 |

The frontend communicates with the Go backend to retrieve this information.

#### Component 2: Backend

The backend is written in Go.

Its main responsibilities are:

- Starting an HTTP server.
- Receiving HTTP requests.
- Processing requests.
- Communicating with the database.
- Returning responses to the frontend.

For example:

When the frontend requests:

```
GET /api/menu
```

The backend retrieves all drinks from the database and returns them as JSON.

#### Component 3: Database

The database is PostgreSQL.

It stores information such as:

**Drinks**

| ID | Name   | Price |
|----|--------|-------|
| 1  | Coffee | 3.00  |
| 2  | Tea    | 2.50  |

**Orders**

| ID | Drink ID | Amount |
|----|----------|--------|
| 1  | 1        | 3      |
| 2  | 2        | 5      |

The Drink ID in the orders table identifies which drink was ordered.

For example, the first order means:

3 coffees were ordered.

These are illustrative values. Your supplied database code still contains TODOs for inserting actual drinks and orders.

### 2. What is Docker, and why do we need it?

Normally, to run your Go application on another computer, that computer needs the correct environment.

For example:

- The application must be compiled.
- Dependencies must be available during compilation.
- PostgreSQL must be installed or accessible.
- The correct configuration must be provided.

This can become complicated.

Docker solves this problem by packaging an application and its required runtime environment into a container.

A container is an isolated environment in which an application runs.

For this homework, you will have two containers:

| Container            | Purpose                |
|----------------------|------------------------|
| PostgreSQL container | Runs the database      |
| OrderService container | Runs the Go HTTP server |

The Go application communicates with PostgreSQL to read and write data.

#### Why use two containers?

Because the database and application are separate services.

This allows you to:

- Restart the application without restarting the database.
- Update the application independently.
- Keep the database data persistent.
- Deploy the services more easily.

**Important:** Containers are isolated by default. They cannot automatically reach each other using `127.0.0.1`.

Your homework suggests using `--network host` so both containers share the host network on a supported Linux Docker setup.

---

## PART 2: What exactly does the homework ask you to do?

There are six main tasks.

### Task 1: Start a PostgreSQL container

You must start PostgreSQL version 18 using Docker commands.

The required image is:

```
postgres:18
```

An image is a template used to create a container.

For example:

- `postgres:18` is the image.
- `order-db` can be the name of the running container.

You also need to configure PostgreSQL using environment variables.

Your homework provides:

| Variable          | Value     | Meaning                                    |
|-------------------|-----------|--------------------------------------------|
| POSTGRES_DB       | order     | Database name                              |
| POSTGRES_USER     | docker    | Database username                          |
| POSTGRES_PASSWORD | docker    | Database password                          |
| PGPORT            | 5432      | PostgreSQL port                            |
| DB_HOST           | 127.0.0.1 | Database address used by the Go application |

#### What are environment variables?

Environment variables are configuration values provided to a program when it runs.

Instead of writing the database password directly into your Go code, you provide it through an environment variable.

For example:

```
POSTGRES_PASSWORD=docker
```

Your Go application can read that value when connecting to PostgreSQL.

This makes the application easier to configure in different environments.

### Task 2: Make the database persistent

Normally, data stored only inside a container's writable layer can be lost when that container is removed.

Your task is to use a Docker volume.

A volume stores data separately from the container.

The homework specifically requires mounting the volume at:

```
/var/lib/postgresql/18/docker
```

This is the PostgreSQL 18 data directory used in the assignment.

#### Example

Suppose you have 100 orders in the database.

You stop and remove the PostgreSQL container.

Then you create another PostgreSQL container using the same volume.

The 100 orders should still exist.

That is the purpose of persistent storage.

### Task 3: Connect a database viewer

You must connect a database management tool to PostgreSQL.

Examples:

- GoLand
- VS Code with a PostgreSQL extension
- DBeaver

These tools allow you to inspect the database.

For example, using DBeaver, you can:

- Connect to PostgreSQL.
- Open the `order` database.
- View the drinks table.
- View the orders table.
- Execute SQL queries.

This helps you verify that your Go application is correctly storing data.

### Task 4: Prepopulate the database

Prepopulating means automatically inserting initial data into the database.

For example, when your application starts for the first time, it could insert:

- Coffee
- Tea
- Cola

And some example orders.

This ensures that the frontend has data to display immediately.

Your homework asks you to implement this functionality in Go.

It also uses GORM, a Go library that makes database operations easier.

We'll examine this in detail when discussing `db.go`.

### Task 5: Create a multi-stage Dockerfile

This is one of the most important parts of the exercise.

#### What is a Dockerfile?

A Dockerfile contains instructions for creating a Docker image.

Your homework requires a multi-stage Dockerfile.

This means using two stages to build one final image.

#### Stage 1: Builder

Uses:

```
golang:1.27
```

Its job is to:

- Create the `/app` working directory.
- Copy your project files into it.
- Execute the build script.
- Compile the Go application.

The result is an executable binary:

```
/app/ordersystem
```

#### Stage 2: Runtime

Uses:

```
alpine
```

Alpine is a lightweight Linux distribution.

Its job is to:

- Copy the compiled executable from the builder.
- Store it in the runtime image.
- Execute it when the container starts.

#### Why use two stages?

Because you do not need the entire Go compiler and build environment to run a compiled Go program.

For example:

**Without multi-stage builds:**

The final image might contain:

- Go compiler
- Build tools
- Source code
- Dependencies
- Compiled application

**With multi-stage builds:**

The final image contains mainly:

- Alpine Linux
- Required runtime files
- Compiled application

**Main benefit:** A smaller and simpler final Docker image.

### Task 6: Build, run, and automate everything

Finally, you must:

- Build the OrderService Docker image.
- Start the PostgreSQL container.
- Start the OrderService container.
- Provide the required environment variables.
- Create scripts containing the Docker commands.

The idea is that you should not have to manually type every Docker command each time.

Instead, you could run:

```
./run.sh
```

And the script would build and start the required containers.

---

## PART 3: Explanation of the provided solution

Now let's examine the files you provided.

### 3.1 go.mod and go.sum

These files manage your Go project's dependencies.

#### go.mod

Your file begins with:

```go
module ordersystem

go 1.27
```

This tells Go:

- The project module is called `ordersystem`.
- The project targets Go 1.27.

Next, you have dependencies such as:

```go
require (
    github.com/go-chi/chi/v5 v5.5.0
    gorm.io/driver/postgres v1.6.3
    gorm.io/gorm v1.31.2
)
```

These are external libraries used by your application.

| Library                | Purpose                            |
|------------------------|------------------------------------|
| chi                    | Handles HTTP routing               |
| GORM                   | Simplifies database operations     |
| GORM PostgreSQL driver | Connects GORM to PostgreSQL        |
| swaggo                 | Generates API documentation        |
| render                 | Helps generate HTTP responses      |

#### go.sum

This file contains cryptographic checksums of dependencies.

Its purpose is to help Go verify that downloaded dependencies match the expected versions and contents.

**Connection to the homework:**

During the Docker build, Go downloads the required dependencies using these files.

You generally do not edit `go.sum` manually.

### 3.2 main.go: Starting the application

This is the entry point of your application.

Let's break it down.

#### Step 1: Start the application

```go
func main() {
    slog.Info("Order System starting")
```

The `main()` function is where execution begins.

The first line logs a message indicating that the application is starting.

#### Step 2: Connect to PostgreSQL

```go
db, err := repository.NewDatabaseHandler()

if err != nil {
    log.Fatalln(err)
}
```

This is an important part.

The function:

```go
repository.NewDatabaseHandler()
```

is responsible for:

- Connecting to PostgreSQL.
- Creating or updating database tables.
- Inserting initial data if necessary.

It returns a database handler that the application uses to interact with PostgreSQL.

If the connection fails, the application terminates.

#### Step 3: Create the HTTP router

```go
r := chi.NewRouter()
r.Use(middleware.Logger)
```

A router determines which function should handle an incoming HTTP request.

For example:

- `/api/menu` retrieves drinks.
- `/api/order` creates an order.

`middleware.Logger` logs HTTP requests.

#### Step 4: Load the frontend

Your code contains:

```go
//go:embed frontend/*
var embeddedFrontend embed.FS
```

This embeds the frontend files directly into the compiled Go executable.

What does that mean?

Normally, a web server might need a separate HTML file on the filesystem.

With embedding, the HTML becomes part of the compiled application.

This is especially useful for Docker.

You only need to copy the compiled binary into the final container because the frontend is already included.

Then:

```go
r.Get("/", func(w http.ResponseWriter, r *http.Request) {
    http.ServeFileFS(w, r, staticFS, "index.html")
})
```

When a user visits:

```
http://localhost:3000/
```

the server returns the frontend page.

#### Step 5: Define API routes

Your application has these routes:

| Route                 | HTTP method | Purpose                          |
|-----------------------|-------------|----------------------------------|
| `/`                   | GET         | Display frontend                 |
| `/api/menu`           | GET         | Retrieve drinks                  |
| `/api/order/all`      | GET         | Retrieve all orders              |
| `/api/order/totalled` | GET         | Retrieve total quantities ordered |
| `/api/order`          | POST        | Create a new order               |
| `/openapi/*`          | GET         | Swagger documentation            |

For example:

```go
r.Get("/api/menu", rest.GetMenu(db))
```

This means:

When the server receives a GET request to `/api/menu`, it calls the `GetMenu` handler.

Notice that `db` is passed into the function.

This allows the handler to access the database.

#### Step 6: Start the HTTP server

```go
err = http.ListenAndServe(":3000", r)
```

This starts the HTTP server on port 3000.

The server waits for incoming requests and uses the router to handle them.

#### How does main.go fulfill the homework?

It provides the application that will run inside the Docker container.

It also initializes the PostgreSQL connection when the application starts.

### 3.3 model files: Defining database structures

Your `model` folder contains structures that represent database records.

#### base.go

```go
type Base struct {
    ID        uint `json:"id" gorm:"primarykey"`
    CreatedAt time.Time `json:"created_at"`
    UpdatedAt time.Time `json:"updated_at"`
    DeletedAt gorm.DeletedAt `gorm:"index"`
}
```

This structure contains common fields.

| Field     | Purpose                    |
|-----------|----------------------------|
| ID        | Unique identifier          |
| CreatedAt | When the record was created |
| UpdatedAt | When it was last modified  |
| DeletedAt | Used for soft deletion     |

**What is soft deletion?**

Instead of permanently deleting a database record, GORM can mark it as deleted.

This is done using the `DeletedAt` field.

The record remains in the database but is normally excluded from GORM queries.

#### drink.go

```go
type Drink struct {
    Base
    Name        string  `json:"name" gorm:"unique,not null"`
    Price       float32 `json:"price"`
    Description string  `json:"description"`
}
```

This represents a drink.

For example:

| ID | Name   | Price | Description     |
|----|--------|-------|-----------------|
| 1  | Coffee | 3.00  | Hot coffee      |
| 2  | Cola   | 2.50  | Cold soft drink |

Notice:

```go
Base
```

This means the `Drink` structure embeds the fields from `Base`.

Therefore, every drink also has an ID and timestamps.

#### order.go

```go
type Order struct {
    Base
    Amount uint64 `json:"amount"`

    DrinkID uint `json:"drink_id" gorm:"not null"`
    Drink   Drink `json:"drink"`
}
```

This represents an order.

For example:

```json
{
    "amount": 3,
    "drink_id": 1
}
```

This means:

Order 3 units of the drink with ID 1.

**What is DrinkID?**

It is a foreign key.

A foreign key connects records from different tables.

For example:

The drinks table contains:

| ID | Name   |
|----|--------|
| 1  | Coffee |
| 2  | Tea    |

The orders table contains:

| ID | DrinkID | Amount |
|----|---------|--------|
| 10 | 1       | 3      |

Because `DrinkID = 1`, the order refers to Coffee.

**How do these models fulfill the homework?**

GORM uses these structures to create the PostgreSQL tables automatically.

You do not need to manually write SQL statements to create each table.

### 3.4 db.go: Connecting to and managing PostgreSQL

This is one of the most important files in the entire exercise.

It handles database operations.

#### Step 1: Define the database handler

```go
type DatabaseHandler struct {
    dbConn *gorm.DB
}
```

This structure stores the GORM database connection.

The application uses it to execute database operations.

#### Step 2: Connect to the database

```go
func NewDatabaseHandler() (*DatabaseHandler, error) {
    slog.Info("Connecting to database")

    dsn, err := getDsn()
```

First, the application calls:

```go
getDsn()
```

**What is a DSN?**

DSN stands for Data Source Name.

It is a connection string containing the information required to connect to a database.

For your application, it will look like:

```
host=127.0.0.1 user=docker password=docker dbname=order port=5432
```

Each part has a purpose:

| Parameter | Meaning                     |
|-----------|-----------------------------|
| host      | Where PostgreSQL is running |
| user      | Database username           |
| password  | Database password           |
| dbname    | Database name               |
| port      | PostgreSQL port             |

#### Step 3: Read environment variables

Inside `getDsn()`:

```go
dbUser, ok := os.LookupEnv("POSTGRES_USER")
```

This retrieves the environment variable `POSTGRES_USER`.

In your case:

```
POSTGRES_USER=docker
```

Therefore:

`dbUser` becomes `"docker"`.

The same happens for:

- `POSTGRES_PASSWORD`
- `POSTGRES_DB`
- `PGPORT`
- `DB_HOST`

If any variable is missing, the function returns an error.

**Why is this important?**

Because your homework explicitly requires environment variables.

Your database configuration is not hardcoded inside the Go application.

Instead, it comes from `debug.env`.

This is exactly what the assignment asks for.

#### Step 4: Open the PostgreSQL connection

```go
dbConn, err := gorm.Open(
    postgres.New(postgres.Config{DSN: dsn}),
    &gorm.Config{},
)
```

This connects GORM to PostgreSQL using the connection string.

After this, your Go application can communicate with the database.

#### Step 5: Create the database tables

```go
err = dbConn.AutoMigrate(
    &model.Drink{},
    &model.Order{},
)
```

This is a very important GORM function.

**What does AutoMigrate do?**

It creates missing database tables and updates supported schema elements based on your Go models.

For example, GORM sees:

`model.Drink`

and creates a corresponding drinks table if it does not exist.

Similarly:

`model.Order`

creates the orders table.

It also handles the defined relationships and constraints.

This is how your Go models become PostgreSQL tables.

#### Step 6: Prepopulate the database

```go
err = prepopulate(dbConn)
```

This calls the function responsible for inserting initial data.

Let's examine it.

```go
func prepopulate(dbConn *gorm.DB) error {
    var exists bool

    err := dbConn.Model(&model.Drink{}).
        Select("count(*) > 0").
        Find(&exists).
        Error
```

This checks whether the drinks table already contains records.

The SQL idea is:

```sql
SELECT COUNT(*) > 0 FROM drinks;
```

If the table contains drinks, `exists` becomes true.

Then:

```go
if exists {
    return nil
}
```

The function exits without inserting more data.

**Why check this?**

Imagine starting your application five times.

Without this check, the application might insert the same example drinks five times.

The check helps prevent duplicate initial data.

**Important: Your solution is incomplete here**

Your provided code contains:

```go
// create drink menu
// todo create drinks
// todo create orders
```

These TODOs have not been implemented.

Therefore, your current code does not actually prepopulate the database.

It only checks whether initial data already exists.

**Example implementation**

You could replace those TODOs with:

```go
drinks := []model.Drink{
    {
        Name: "Coffee",
        Price: 3.00,
        Description: "Hot coffee",
    },
    {
        Name: "Tea",
        Price: 2.50,
        Description: "Hot tea",
    },
    {
        Name: "Cola",
        Price: 2.00,
        Description: "Cold soft drink",
    },
}

if err := dbConn.Create(&drinks).Error; err != nil {
    return err
}

orders := []model.Order{
    {DrinkID: drinks[0].ID, Amount: 3},
    {DrinkID: drinks[1].ID, Amount: 2},
    {DrinkID: drinks[2].ID, Amount: 5},
}

return dbConn.Create(&orders).Error
```

What happens here?

1. Three drinks are created.
2. GORM inserts them into PostgreSQL.
3. PostgreSQL generates their IDs.
4. Three example orders are created using those IDs.
5. The orders are inserted into PostgreSQL.

For a more robust implementation, the inserts should be performed inside a database transaction so that partial failures do not leave incomplete initial data.

#### Step 7: Retrieve drinks

```go
func (db *DatabaseHandler) GetDrinks() (
    drinks []model.Drink,
    err error,
) {
    err = db.dbConn.Find(&drinks).Error

    if err != nil {
        return nil, err
    }

    return drinks, nil
}
```

The important line is:

```go
db.dbConn.Find(&drinks)
```

This retrieves drink records from the database.

It is roughly equivalent to:

```sql
SELECT * FROM drinks;
```

The resulting drinks are returned to the caller.

#### Step 8: Retrieve orders

```go
db.dbConn.Find(&orders)
```

This retrieves order records.

It works similarly to `GetDrinks()`.

#### Step 9: Calculate total orders

Your code contains:

```sql
SELECT
    drink_id,
    SUM(amount) AS total_amount_ordered
FROM orders
WHERE deleted_at IS NULL
GROUP BY drink_id
ORDER BY drink_id;
```

Let's understand this with an example.

Suppose the orders table contains:

| Drink ID | Amount |
|----------|--------|
| 1        | 3      |
| 1        | 2      |
| 2        | 4      |
| 2        | 1      |

The query groups orders by drink ID and sums their amounts.

Result:

| Drink ID | Total Amount Ordered |
|----------|----------------------|
| 1        | 5                    |
| 2        | 5                    |

This information is used to display the total-orders bar chart on the frontend.

`WHERE deleted_at IS NULL` excludes soft-deleted orders.

#### Step 10: Add an order

```go
func (db *DatabaseHandler) AddOrder(
    order *model.Order,
) error {
    err := db.dbConn.Create(order).Error

    if err != nil {
        return err
    }

    return nil
}
```

The important part is:

```go
db.dbConn.Create(order)
```

This inserts a new order into PostgreSQL.

For example:

An order with `DrinkID = 1` and `Amount = 3` creates a database record representing three units of drink 1.

#### How does db.go fulfill the homework?

It fulfills the database integration requirements by:

- Reading environment variables.
- Connecting to PostgreSQL.
- Creating tables with GORM.
- Providing database operations.
- Preparing the logic for initial data insertion.

However, the prepopulation TODOs still need to be completed.

### 3.5 api.go: Handling HTTP requests

This file connects HTTP requests to the database functions.

It contains four main handlers.

#### Handler 1: GetMenu

```go
func GetMenu(db *repository.DatabaseHandler) http.HandlerFunc {
    return func(w http.ResponseWriter, r *http.Request) {
        allDrinks, err := db.GetDrinks()
```

When a user requests:

```
GET /api/menu
```

the function calls:

```go
db.GetDrinks()
```

This retrieves the drinks from PostgreSQL.

Then:

```go
render.JSON(w, r, allDrinks)
```

returns the result as JSON.

For example:

```json
[
    {
        "id": 1,
        "name": "Coffee",
        "price": 3.0,
        "description": "Hot coffee"
    }
]
```

The frontend can then display the menu.

#### Handler 2: GetOrders

This handles:

```
GET /api/order/all
```

It calls:

```go
db.GetOrders()
```

and returns the orders as JSON.

#### Handler 3: GetOrdersTotal

This handles:

```
GET /api/order/totalled
```

It calls:

```go
db.GetTotalledOrders()
```

This executes the SQL aggregation query discussed earlier.

The frontend uses the result to display the total-orders chart.

#### Handler 4: PostOrder

This handles:

```
POST /api/order
```

Its purpose is to create a new order.

First:

```go
var order model.Order
err := json.NewDecoder(r.Body).Decode(&order)
```

This converts the incoming JSON request into a Go `Order` structure.

For example, the request body might contain:

```json
{
    "amount": 3,
    "drink_id": 1
}
```

Then:

```go
err = db.AddOrder(&order)
```

inserts the order into PostgreSQL.

If successful, the API returns `"ok"`.

#### Why is api.go important?

It connects the frontend and the database.

The frontend does not directly execute SQL queries.

Instead, it sends HTTP requests to the Go backend, which accesses PostgreSQL.

### 3.6 index.html: The frontend

This file implements the user interface.

It uses:

- HTML for page structure.
- CSS for styling.
- JavaScript for application behavior.
- Plotly for charts.

There are three important sections.

#### Section 1: Drink menu

```js
fetch("/api/menu")
```

This sends a GET request to your Go backend.

The backend retrieves drinks from PostgreSQL and returns them.

JavaScript then displays the drinks on the webpage.

#### Section 2: Total orders chart

```js
fetch("/api/order/totalled")
```

This retrieves the total quantities ordered for each drink.

Plotly then creates a bar chart.

For example:

- Coffee: 10
- Tea: 5
- Cola: 8

#### Section 3: Order history chart

```js
fetch("/api/order/all")
```

This retrieves all orders.

JavaScript sorts them by creation time and calculates cumulative order quantities.

For example:

| Time  | New Quantity | Cumulative Quantity |
|-------|--------------|---------------------|
| 10:00 | 3            | 3                   |
| 10:15 | 2            | 5                   |
| 10:30 | 4            | 9                   |

Plotly uses these values to display a line chart.

#### Connection to the homework

The frontend is mainly part of your existing HTTP server from Exercise 3.

The Docker task is to package this application so it can run inside a container.

Because the frontend is embedded into the Go binary, you do not need to copy `index.html` separately into the runtime container.

### 3.7 debug.env: Environment variables

Your file contains:

```
POSTGRES_DB=order
POSTGRES_USER=docker
POSTGRES_PASSWORD=docker
PGPORT=5432
DB_HOST=127.0.0.1
```

This file contains the database configuration.

#### How is it used?

Docker supports the `--env-file` option.

For example:

```sh
docker run --env-file debug.env ...
```

This makes the variables available inside the container.

Your Go application reads them using:

```go
os.LookupEnv("POSTGRES_USER")
```

#### Important distinction

The same environment file can be passed to both containers, but they use its variables differently.

**PostgreSQL container:**

Uses `POSTGRES_DB`, `POSTGRES_USER`, and `POSTGRES_PASSWORD` to initialize the database on first startup.

**OrderService container:**

Uses the values to construct its database connection string.

`DB_HOST` is specifically used by your Go application.

#### Why use this approach?

It separates configuration from application code.

You can change the database connection settings without recompiling the application.

The example password `docker` is suitable for the exercise but should not be used as a production password.

### 3.8 build-application.sh: Compiling the Go application

Your script contains:

```sh
#!/bin/sh

set -e

cd /app

go mod download

CGO_ENABLED=0 GOOS=linux go build -o /app/ordersystem
```

Let's understand each line.

#### Line 1

```sh
#!/bin/sh
```

This tells the operating system to execute the script using the shell.

#### Line 2

```sh
set -e
```

This tells the script to stop if a command fails.

For example, if dependency downloading fails, the script should not continue to compile the application.

#### Line 3

```sh
cd /app
```

Changes the current directory to `/app`.

This is where the Dockerfile copies the project files.

#### Line 4

```sh
go mod download
```

Downloads the Go dependencies specified by the module files.

#### Line 5

```sh
CGO_ENABLED=0 GOOS=linux go build -o /app/ordersystem
```

This is the actual compilation command.

Let's break it down.

| Part                  | Meaning                           |
|-----------------------|-----------------------------------|
| CGO_ENABLED=0         | Disable CGO                       |
| GOOS=linux            | Compile for Linux                 |
| go build              | Compile the application           |
| -o /app/ordersystem   | Save the executable at this path  |

**What is the output?**

A compiled executable called:

```
ordersystem
```

located at:

```
/app/ordersystem
```

This executable contains your Go application and embedded frontend.

**Important:** The provided script does not explicitly set `GOARCH`, so it uses the target architecture selected by the Go build environment.

**How does it fulfill the homework?**

The assignment explicitly states that the first Docker stage must execute `scripts/build-application.sh`.

This script performs the compilation required by that stage.

### 3.9 Dockerfile: The most important Docker component

Your Dockerfile implements the multi-stage build.

Here is a corrected version of the solution, with the explanatory text converted into valid Dockerfile comments and the correct application port:

```dockerfile
# Stage 1: Builder
FROM golang:1.27 AS builder

WORKDIR /app

# Copy all project files
COPY . .

# Compile the application
RUN chmod +x scripts/build-application.sh \
    && ./scripts/build-application.sh


# Stage 2: Runtime
FROM alpine:latest

WORKDIR /root/

# Install certificates
RUN apk --no-cache add ca-certificates

# Copy the compiled application
COPY --from=builder /app/ordersystem /root/ordersystem

# Document the application's listening port
EXPOSE 3000

# Start the application
ENTRYPOINT ["./ordersystem"]
```

Let's examine each stage.

#### Stage 1: Builder

**FROM**

```dockerfile
FROM golang:1.27 AS builder
```

This tells Docker to use the Go 1.27 image.

The stage is named `builder`.

It contains the Go compiler and tools required to build the application.

**WORKDIR**

```dockerfile
WORKDIR /app
```

This sets the working directory inside the image to `/app`.

Subsequent commands operate relative to this directory.

**COPY**

```dockerfile
COPY . .
```

This copies the project files from the Docker build context into `/app`.

For example:

- main.go
- go.mod
- go.sum
- repository/
- model/
- rest/
- frontend/
- scripts/

**RUN**

```dockerfile
RUN chmod +x scripts/build-application.sh \
    && ./scripts/build-application.sh
```

This performs two operations.

First:

`chmod +x`

Makes the build script executable.

Second:

Executes the build script.

The script compiles the Go application and creates:

```
/app/ordersystem
```

At this point, the application has been compiled successfully.

#### Stage 2: Runtime

**FROM**

```dockerfile
FROM alpine:latest
```

This starts a new stage using Alpine Linux.

The final image does not inherit the entire Go build environment.

**WORKDIR**

```dockerfile
WORKDIR /root/
```

Sets the working directory to `/root/`.

**RUN**

```dockerfile
RUN apk --no-cache add ca-certificates
```

Installs CA certificates.

These can be useful if the application needs to establish trusted HTTPS connections.

**COPY from builder**

```dockerfile
COPY --from=builder /app/ordersystem /root/ordersystem
```

This is the key instruction in the multi-stage Dockerfile.

It copies the compiled binary from the builder stage into the runtime stage.

Notice:

```
--from=builder
```

This tells Docker to copy from the stage named `builder`.

The Go compiler and source code are not copied into the runtime stage.

Only the compiled executable is copied.

**EXPOSE**

```dockerfile
EXPOSE 3000
```

This documents that the application listens on port 3000.

Your provided Dockerfile uses `EXPOSE 8080`, but your `main.go` actually starts the server on port 3000.

Therefore, 3000 is the correct value.

Also remember that `EXPOSE` does not publish the port by itself.

**ENTRYPOINT**

```dockerfile
ENTRYPOINT ["./ordersystem"]
```

This tells Docker what to execute when the container starts.

In this case, Docker runs your compiled Go application.

The application then:

1. Starts.
2. Reads environment variables.
3. Connects to PostgreSQL.
4. Creates or updates tables.
5. Runs the prepopulation function.
6. Starts the HTTP server on port 3000.

#### How does the Dockerfile fulfill the homework?

It satisfies the main multi-stage requirements:

| Requirement              | Implementation                       |
|--------------------------|--------------------------------------|
| Builder uses Go 1.27     | `FROM golang:1.27`                   |
| Copy files to /app       | `WORKDIR /app` and `COPY . .`        |
| Execute build script     | `RUN ./scripts/build-application.sh` |
| Create compiled binary   | `go build -o /app/ordersystem`       |
| Runtime uses Alpine      | `FROM alpine:latest`                 |
| Copy binary from builder | `COPY --from=builder ...`            |
| Start application        | `ENTRYPOINT`                         |

### 3.10 run.sh: Automating Docker commands

Your provided file contains only a TODO:

```sh
#!/bin/sh

# todo
# docker build
# docker run db
# docker run orderservice
```

Therefore, this part of the solution is not complete.

The homework asks you to create a script containing the commands required to start the database and application.

Here is a possible implementation for a Linux Docker host:

```sh
#!/bin/sh
set -e

# Build the OrderService image
docker build -t orderservice .

# Create a persistent volume if necessary
docker volume create postgres-data

# Start PostgreSQL
docker run -d \
  --name order-db \
  --network host \
  --env-file debug.env \
  -v postgres-data:/var/lib/postgresql/18/docker \
  postgres:18

# Wait until PostgreSQL is ready
until docker exec order-db pg_isready -U docker -d order
do
  sleep 1
done

# Start OrderService
docker run -d \
  --name orderservice \
  --network host \
  --env-file debug.env \
  orderservice
```

Let's understand the important commands.

#### Command 1: Build the image

```sh
docker build -t orderservice .
```

This creates a Docker image using the Dockerfile in the current directory.

- `docker build` builds an image.
- `-t orderservice` gives the image a name.
- `.` specifies the build context.

#### Command 2: Create a Docker volume

```sh
docker volume create postgres-data
```

This creates a persistent Docker volume named `postgres-data`.

The volume is independent of the database container.

#### Command 3: Start PostgreSQL

```sh
docker run -d \
  --name order-db \
  --network host \
  --env-file debug.env \
  -v postgres-data:/var/lib/postgresql/18/docker \
  postgres:18
```

Breakdown:

| Option               | Meaning                        |
|----------------------|--------------------------------|
| docker run           | Create and start a container   |
| -d                   | Run in the background          |
| --name order-db      | Name the container             |
| --network host       | Use the host network           |
| --env-file debug.env | Provide environment variables  |
| -v                   | Mount persistent storage       |
| postgres:18          | Use PostgreSQL 18              |

The volume mount:

```
postgres-data:/var/lib/postgresql/18/docker
```

means PostgreSQL's data directory is stored in the Docker volume.

This fulfills the persistence requirement.

#### Command 4: Wait for PostgreSQL

```sh
until docker exec order-db pg_isready -U docker -d order
do
    sleep 1
done
```

This repeatedly checks whether PostgreSQL is accepting connections.

Why is this needed?

Because PostgreSQL may take a few seconds to initialize.

If the Go application starts too early, its database connection may fail.

Waiting for PostgreSQL avoids this common startup problem.

#### Command 5: Start OrderService

```sh
docker run -d \
  --name orderservice \
  --network host \
  --env-file debug.env \
  orderservice
```

This starts the Go application container.

Notice that it uses:

```
--network host
```

This is important because your environment file specifies:

```
DB_HOST=127.0.0.1
```

With host networking on Linux, the Go application can use this address to reach PostgreSQL running on the same host network.

Without host networking, `127.0.0.1` inside the application container would refer to the application container itself.

**Note:** This example is intended for a Linux host with Docker host networking. Docker Desktop may require additional host-networking support and configuration. Also, this script assumes the named containers do not already exist; rerunning it without removing or restarting them will cause name conflicts.

### 3.11 build-openapi-docs.sh: Generating API documentation

Your script contains:

```sh
#!/bin/sh

cd ..

DIRECTORIES="./"

"$(go env GOPATH)/bin/swag" init \
    --pd \
    --st \
    -g main.go \
    --dir "${DIRECTORIES}" \
    -o docs
```

This script uses the `swag` tool to generate Swagger documentation from Go comments.

For example, your API handler contains:

```go
// GetMenu godoc
// @tags Menu
// @Description Returns the menu of all drinks
// @Produce json
// @Success 200 {array} model.Drink
// @Router /api/menu [get]
```

These comments describe the API endpoint.

The `swag` tool reads them and generates API documentation.

#### What is Swagger?

Swagger provides a structured description of your HTTP API.

It documents information such as:

- Available endpoints.
- HTTP methods.
- Expected request bodies.
- Response formats.
- Status codes.

Your application exposes the documentation through:

```
/openapi/*
```

For example:

```
http://localhost:3000/openapi/index.html
```

#### How does this relate to the homework?

Swagger is not the main focus of Exercise 4.

It is part of the existing Go application.

The generated documentation is included in the compiled application through the imported `docs` package.

### 3.12 Swagger files

You provided three generated documentation files:

- `docs.go`
- `swagger.json`
- `swagger.yaml`

They describe the same API in different formats.

#### docs.go

Contains Go code that registers the generated Swagger specification.

#### swagger.json

Contains the API specification in JSON format.

#### swagger.yaml

Contains the API specification in YAML format.

These files describe the endpoints, models, and responses.

You generally do not need to edit them manually.

Instead, you update the API comments and regenerate the documentation.

---

## PART 4: How everything works together

Let's follow what happens when you run the completed project.

### Step 1: Build the Docker image

You execute:

```sh
docker build -t orderservice .
```

Docker reads your Dockerfile.

During the builder stage:

1. Go 1.27 is loaded.
2. Your project files are copied into `/app`.
3. The build script executes.
4. Dependencies are downloaded.
5. The application is compiled.

During the runtime stage:

1. Alpine Linux is loaded.
2. The compiled binary is copied.
3. The final image is prepared to start the application.

The result is a Docker image called `orderservice`.

### Step 2: Start PostgreSQL

You start the database container using:

```
postgres:18
```

PostgreSQL reads the environment variables.

It initializes the database named `order` if the data directory is new.

The Docker volume stores the database files persistently.

### Step 3: Start OrderService

You start the application container.

Docker executes:

```
./ordersystem
```

The Go application begins running.

### Step 4: Connect to PostgreSQL

The application calls:

```go
NewDatabaseHandler()
```

This reads the database configuration from environment variables.

It connects to PostgreSQL using GORM.

### Step 5: Initialize the database

GORM executes:

```go
AutoMigrate()
```

This creates the required database tables if they do not already exist.

Next, the application calls:

```go
prepopulate()
```

Once you complete the TODOs, it inserts the initial drinks and orders when appropriate.

### Step 6: Start the HTTP server

The application starts listening on:

```
localhost:3000
```

The frontend becomes accessible through the browser.

### Step 7: User opens the website

The browser requests:

```
GET /
```

The Go application returns the embedded `index.html` page.

JavaScript then sends a request to:

```
GET /api/menu
```

The Go backend retrieves drinks from PostgreSQL.

The drinks are returned as JSON.

The frontend displays them.

### Step 8: User creates an order

Suppose a client sends:

```json
{
    "drink_id": 1,
    "amount": 3
}
```

to:

```
POST /api/order
```

The following happens:

1. The HTTP router selects `PostOrder`.
2. `PostOrder` reads the JSON request.
3. The JSON is converted into a Go `Order`.
4. `db.AddOrder()` is called.
5. GORM inserts the order into PostgreSQL.
6. The backend returns a successful response.

When the frontend next retrieves the order totals, the new order is included.

---

## PART 5: Does the provided solution fulfill all homework requirements?

Let's check each requirement.

| Homework requirement                    | Status          | Explanation                                         |
|-----------------------------------------|-----------------|-----------------------------------------------------|
| Start PostgreSQL 18 container           | ⚠️ Incomplete   | Docker command missing from original `run.sh`       |
| Use environment variables for database  | ✅ Implemented  | `debug.env` contains the required values            |
| Make database storage persistent        | ⚠️ Incomplete   | Volume mount still needs to be included in the run script |
| Connect a database viewer               | ⚠️ Not shown    | Must be done in GoLand, VS Code, or DBeaver         |
| Prepopulate database                    | ❌ Incomplete   | `prepopulate()` contains TODOs                      |
| Create multi-stage Dockerfile           | ✅ Mostly done  | Two stages are correctly defined                    |
| Use golang:1.27                         | ✅ Done         | Builder image                                       |
| Copy project files to /app              | ✅ Done         | `COPY . .`                                          |
| Execute build script                    | ✅ Done         | Dockerfile runs the script                          |
| Create binary at /app/ordersystem       | ✅ Done         | Build script                                        |
| Use Alpine runtime                      | ✅ Done         | Second Docker stage                                 |
| Copy binary into runtime image          | ✅ Done         | `COPY --from=builder`                               |
| Start application automatically         | ✅ Done         | `ENTRYPOINT`                                        |
| Build and run OrderService              | ⚠️ Incomplete   | Commands missing from original `run.sh`             |
| Pass environment variables to OrderService | ⚠️ Incomplete | Must use `--env-file debug.env`                     |
| Create automation scripts               | ⚠️ Incomplete   | Original `run.sh` is only a TODO                    |

### Additional issues to correct

#### 1. Wrong exposed port

Your Dockerfile contains:

```dockerfile
EXPOSE 8080
```

But `main.go` uses port 3000.

Change it to:

```dockerfile
EXPOSE 3000
```

#### 2. Missing prepopulation code

The `prepopulate()` function currently does not insert drinks or orders.

You must complete that part.

#### 3. Incomplete run script

You need Docker commands for:

- Building the image.
- Creating the persistent volume.
- Starting PostgreSQL.
- Starting OrderService.

#### 4. Database viewer connection

To connect DBeaver on the suggested Linux host-network setup, use:

| Setting  | Value     |
|----------|-----------|
| Host     | localhost |
| Port     | 5432      |
| Database | order     |
| Username | docker    |
| Password | docker    |

#### 5. Invalid comments in the pasted scripts

Some of your pasted files contain explanatory lines such as:

```
Copy all project files into the builder container
```

In a real Dockerfile, this must begin with `#`.

Similarly, explanatory text inside shell scripts must be written as comments.

Otherwise, those lines may cause execution errors.

---

## PART 6: The most important concepts to remember

For your understanding of this exercise, these are the key concepts.

| Concept               | Simple explanation                                      |
|-----------------------|---------------------------------------------------------|
| Docker                | Software for running applications in containers        |
| Docker image          | Template used to create a container                     |
| Docker container      | Running instance of an image                            |
| Dockerfile            | Instructions for building an image                      |
| Multi-stage build     | Uses separate stages for compilation and execution      |
| Builder stage         | Compiles the Go application                             |
| Runtime stage         | Runs the compiled application                           |
| Alpine                | Lightweight Linux distribution                          |
| Docker volume         | Persistent storage independent of a container           |
| Environment variables | Configuration values supplied at runtime                |
| PostgreSQL            | Database storing drinks and orders                      |
| GORM                  | Go library for database operations                      |
| AutoMigrate           | Creates or updates database tables from Go models       |
| Prepopulation         | Inserts initial database records                        |
| HTTP API              | Allows clients to communicate with the backend          |
| Swagger               | Documents the available API endpoints                   |

---

## Final summary: What have you actually achieved in Exercise 4?

In Exercise 3, you already had a Go HTTP server that could handle requests.

Exercise 4 focuses on deploying that application using Docker and integrating PostgreSQL.

The main changes are:

- **Database integration:** PostgreSQL stores the drinks and orders.
- **GORM:** Your Go application can interact with PostgreSQL without manually writing SQL for every operation.
- **Environment variables:** Database configuration is supplied externally.
- **Persistent storage:** A Docker volume keeps the database data even when its container is removed.
- **Multi-stage Dockerfile:** The application is compiled in a Go builder image and executed in a lightweight Alpine image.
- **Automation:** Shell scripts build and start the containers.

### The three most important files for this homework

If you need to prioritize your understanding, focus on:

#### 1. Dockerfile

- Explains how the application is built and packaged.
- Demonstrates multi-stage containerization.

#### 2. repository/db.go

- Explains how the application connects to PostgreSQL.
- Creates tables and manages database data.
- Contains the prepopulation task.

#### 3. run.sh

- Automates building and starting the Docker containers.
- Configures networking, environment variables, and persistent storage.

The central idea of the entire exercise is to take an existing Go web application, package it into a Docker container, connect it to a separate PostgreSQL container, and ensure that the database data survives container removal.
