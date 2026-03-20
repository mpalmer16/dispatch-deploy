#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="dispatch"
KAFKA_POD="kafka-0"
POSTGRES_POD="postgres-0"

EVENT_ID="$(uuidgen | tr '[:upper:]' '[:lower:]')"
ORDER_ID="$(uuidgen | tr '[:upper:]' '[:lower:]')"
OCCURRED_AT="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

MESSAGE=$(cat <<JSON
{"eventId":"$EVENT_ID","eventType":"order.created","occurredAt":"$OCCURRED_AT","payload":{"orderId":"$ORDER_ID","customerId":"cust_k8s","totalCents":2500,"status":"created"}}
JSON
)

echo "Publishing cluster test event..."
kubectl exec -n "$NAMESPACE" "$KAFKA_POD" -- sh -lc \
  "printf '%s\n' '$MESSAGE' | /opt/kafka/bin/kafka-console-producer.sh --topic orders.created --bootstrap-server kafka:9092"

echo "Waiting for dispatch job row..."
ROW_COUNT="0"
for _ in {1..30}; do
  ROW_COUNT=$(kubectl exec -n "$NAMESPACE" "$POSTGRES_POD" -- psql -U dispatch -d dispatch -tAc \
    "SELECT COUNT(*) FROM dispatch_jobs WHERE order_id = '$ORDER_ID';")

  if [[ "$ROW_COUNT" == "1" ]]; then
    break
  fi

  sleep 1
done

if [[ "$ROW_COUNT" != "1" ]]; then
  echo "ERROR: Expected 1 row for order_id=$ORDER_ID, found $ROW_COUNT"
  exit 1
fi

echo "Cluster flow verified."
kubectl exec -n "$NAMESPACE" "$POSTGRES_POD" -- psql -U dispatch -d dispatch -c \
  "SELECT id, order_id, customer_id, status, region, priority, source_event_id, created_at
   FROM dispatch_jobs
   WHERE order_id = '$ORDER_ID';"
