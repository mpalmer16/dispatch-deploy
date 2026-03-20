#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
POSTGRES_CONTAINER="dispatch-postgres"

EVENT_ID="$(uuidgen | tr '[:upper:]' '[:lower:]')"
ORDER_ID="$(uuidgen | tr '[:upper:]' '[:lower:]')"
CUSTOMER_ID="cust_verify"
TOTAL_CENTS="2500"
STATUS="created"
OCCURRED_AT="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

echo "Sending fresh test event..."
"$ROOT_DIR/send-order-created.sh" \
  "$EVENT_ID" \
  "$ORDER_ID" \
  "$CUSTOMER_ID" \
  "$TOTAL_CENTS" \
  "$STATUS" \
  "$OCCURRED_AT"

echo "Waiting for consumer to process event..."
ROW_COUNT="0"

for _ in {1..30}; do
  ROW_COUNT=$(docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d dispatch -tAc \
    "SELECT COUNT(*) FROM dispatch_jobs WHERE order_id = '$ORDER_ID';")

  if [[ "$ROW_COUNT" == "1" ]]; then
    break
  fi

  sleep 1
done

if [[ "$ROW_COUNT" != "1" ]]; then
  echo "ERROR: Expected 1 row for order_id=$ORDER_ID, found $ROW_COUNT"
  echo "Ensure ./dispatch-kt is running and connected to Kafka before running this script."
  exit 1
fi

echo "Flow verified: dispatch_jobs contains the expected row"
echo
docker exec "$POSTGRES_CONTAINER" psql -U dispatch -d dispatch -c \
  "SELECT id, order_id, customer_id, status, region, priority, source_event_id, created_at
   FROM dispatch_jobs
   WHERE order_id = '$ORDER_ID';"
