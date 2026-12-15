#!/bin/sh

# Stop the script if any command fails
set -e

# Go to the project root directory
cd "$(dirname "$0")/.."

# Build the OrderService Docker image
docker build -t orderservice .

# Create a persistent Docker volume
docker volume create postgres-data

# Remove old containers if they already exist
docker rm -f order-db orderservice 2>/dev/null || true

# Start PostgreSQL 18 container
docker run -d \
  --name order-db \
  --network host \
  --env-file debug.env \
  -v postgres-data:/var/lib/postgresql/18/docker \
  postgres:18

# Wait until PostgreSQL is ready
echo "Waiting for PostgreSQL..."

until docker exec order-db pg_isready -U docker -d order
do
    sleep 1
done

# Start OrderService container
docker run -d \
  --name orderservice \
  --network host \
  --env-file debug.env \
  orderservice

echo "PostgreSQL and OrderService started successfully!"
echo "Open http://localhost:3000"
