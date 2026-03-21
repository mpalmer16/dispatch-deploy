#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
POSTGRES_CONTAINER="dispatch-postgres"
IDEMPOTENCY_KEY="local-verify-$(uuidgen | tr '[:upper:]' '[:lower:]')"
CUSTOMER_ID="cust_verify_$(date +%s)"
TOTAL_CENTS="2500"

if ! curl -fsS http://localhost:3000/health >/dev/null 2>&1; then
  echo "ERROR: Rust order-service is not reachable on http://localhost:3000"
  echo "Run 'make local-start' first."
  exit 1
fi

echo "Creating a fresh order through Rust..."
RESPONSE=$(curl -sS -w '\n%{http_code}' \
  -X POST http://localhost:3000/orders \
  -H "content-type: application/json" \
  -H "Idempotency-Key: $IDEMPOTENCY_KEY" \
  -d "{\"customer_id\":\"$CUSTOMER_ID\",\"total_cents\":$TOTAL_CENTS}")

HTTP_STATUS="$(printf '%s\n' "$RESPONSE" | tail -n 1)"
BODY="$(printf '%s\n' "$RESPONSE" | sed '$d')"

if [[ "$HTTP_STATUS" != "201" ]]; then
  echo "ERROR: expected 201 from order-service, got $HTTP_STATUS"
  echo "$BODY"
  exit 1
fi

ORDER_ID="$(printf '%s' "$BODY" | sed -n 's/.*"id":"\([^"]*\)".*/\1/p')"

if [[ -z "$ORDER_ID" ]]; then
  echo "ERROR: failed to parse order id from response"
  echo "$BODY"
  exit 1
fi

echo "Created order: $ORDER_ID"
echo "Waiting for outbox relay and dispatch consumer..."

PROCESSED_OUTBOX_COUNT="0"
DISPATCH_JOB_COUNT="0"

for _ in {1..30}; do
  PROCESSED_OUTBOX_COUNT=$(docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d dispatch -tAc \
    "SELECT COUNT(*) FROM order_outbox WHERE aggregate_id = '$ORDER_ID' AND processed_at IS NOT NULL;")

  DISPATCH_JOB_COUNT=$(docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d dispatch -tAc \
    "SELECT COUNT(*) FROM dispatch_jobs WHERE order_id = '$ORDER_ID';")

  if [[ "$PROCESSED_OUTBOX_COUNT" == "1" && "$DISPATCH_JOB_COUNT" == "1" ]]; then
    break
  fi

  sleep 1
done

if [[ "$PROCESSED_OUTBOX_COUNT" != "1" || "$DISPATCH_JOB_COUNT" != "1" ]]; then
  echo "ERROR: flow did not complete for order_id=$ORDER_ID"
  echo "processed outbox rows: $PROCESSED_OUTBOX_COUNT"
  echo "dispatch job rows: $DISPATCH_JOB_COUNT"
  echo "Ensure Rust, Go, and Kotlin services are all running."
  exit 1
fi

echo "Flow verified for order_id=$ORDER_ID"
echo
docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d dispatch -c \
  "SELECT id, aggregate_id, event_type, processed_at
   FROM order_outbox
   WHERE aggregate_id = '$ORDER_ID';"
echo
docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d dispatch -c \
  "SELECT id, order_id, customer_id, status, region, priority, source_event_id, created_at
   FROM dispatch_jobs
   WHERE order_id = '$ORDER_ID';"
