#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUST_DIR="$ROOT_DIR/dispatch-rs"
KAFKA_CONTAINER="dispatch-kafka"
POSTGRES_CONTAINER="dispatch-postgres"
TOPIC_NAME="orders.created"
ENV_FILE="$RUST_DIR/.env"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: expected env file at $ENV_FILE"
  exit 1
fi

set -a
source "$ENV_FILE"
set +a

if [[ -z "${DATABASE_URL:-}" ]]; then
  echo "ERROR: DATABASE_URL must be set in $ENV_FILE"
  exit 1
fi

if [[ -z "${TEST_DATABASE_URL:-}" ]]; then
  echo "ERROR: TEST_DATABASE_URL must be set in $ENV_FILE"
  exit 1
fi

echo "Bringing up docker services..."
docker compose up -d

echo "Waiting for services to settle..."
sleep 5

echo "Creating Rust test database if needed..."
TEST_DB_NAME="${TEST_DATABASE_URL##*/}"
TEST_DB_EXISTS=$(docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d postgres -tAc \
  "SELECT 1 FROM pg_database WHERE datname = '$TEST_DB_NAME';")

if [[ "$TEST_DB_EXISTS" != "1" ]]; then
  docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d postgres -c \
    "CREATE DATABASE $TEST_DB_NAME OWNER dispatch;"
fi

echo "Running Rust sqlx migrations..."
cd "$RUST_DIR"
sqlx migrate run --database-url "$DATABASE_URL"
sqlx migrate run --database-url "$TEST_DATABASE_URL"
cd "$ROOT_DIR"

echo "Creating Kafka topic if needed..."
docker exec "$KAFKA_CONTAINER" /opt/kafka/bin/kafka-topics.sh \
  --create \
  --if-not-exists \
  --topic "$TOPIC_NAME" \
  --bootstrap-server localhost:9092 \
  --partitions 1 \
  --replication-factor 1

echo "Verifying Kafka topic exists..."
TOPIC_CHECK=$(docker exec "$KAFKA_CONTAINER" /opt/kafka/bin/kafka-topics.sh \
  --list \
  --bootstrap-server localhost:9092 | grep -Fx "$TOPIC_NAME" || true)

if [[ -z "$TOPIC_CHECK" ]]; then
  echo "ERROR: Kafka topic '$TOPIC_NAME' not found"
  exit 1
fi

echo "Kafka topic verified: $TOPIC_NAME"

echo "Verifying dispatch_jobs table exists..."
TABLE_CHECK=$(docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d dispatch -tAc \
  "SELECT to_regclass('public.dispatch_jobs');")

if [[ "$TABLE_CHECK" != "dispatch_jobs" ]]; then
  echo "ERROR: dispatch_jobs table not found"
  exit 1
fi

echo "dispatch_jobs table exists"

ROW_COUNT=$(docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d dispatch -tAc \
  "SELECT COUNT(*) FROM dispatch_jobs;")

echo "dispatch_jobs row count: $ROW_COUNT"

echo "Verifying orders table exists in test database..."
TEST_TABLE_CHECK=$(docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d "$TEST_DB_NAME" -tAc \
  "SELECT to_regclass('public.orders');")

if [[ "$TEST_TABLE_CHECK" != "orders" ]]; then
  echo "ERROR: orders table not found in test database '$TEST_DB_NAME'"
  exit 1
fi

echo "test database verified: $TEST_DB_NAME"
echo
echo "Setup complete."
echo "Start the local app stack with:"
echo "  make local-start"
echo "Then verify the full flow with:"
echo "  make local-verify"
echo "Or send a direct Kafka test event with:"
echo "  $ROOT_DIR/scripts/local/send-order-created.sh"
echo "Or run an end-to-end verification with:"
echo "  make local-verify"
