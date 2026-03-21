#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="dispatch"
POSTGRES_POD="postgres-0"
PORT_FORWARD_PORT="13000"
IDEMPOTENCY_KEY="k8s-verify-$(uuidgen | tr '[:upper:]' '[:lower:]')"
CUSTOMER_ID="cust_k8s_$(date +%s)"
TOTAL_CENTS="2500"
PORT_FORWARD_PID=""

cleanup() {
  if [[ -n "$PORT_FORWARD_PID" ]]; then
    kill "$PORT_FORWARD_PID" 2>/dev/null || true
    wait "$PORT_FORWARD_PID" 2>/dev/null || true
  fi
}

trap cleanup EXIT

echo "Starting port-forward to order-service..."
kubectl port-forward -n "$NAMESPACE" svc/order-service "$PORT_FORWARD_PORT":3000 >/tmp/dispatch-k8s-port-forward.log 2>&1 &
PORT_FORWARD_PID=$!

for _ in {1..30}; do
  if curl -fsS "http://localhost:$PORT_FORWARD_PORT/health" >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

if ! curl -fsS "http://localhost:$PORT_FORWARD_PORT/health" >/dev/null 2>&1; then
  echo "ERROR: order-service is not reachable through port-forward"
  cat /tmp/dispatch-k8s-port-forward.log
  exit 1
fi

echo "Creating a fresh order through order-service..."
RESPONSE=$(curl -sS -w '\n%{http_code}' \
  -X POST "http://localhost:$PORT_FORWARD_PORT/orders" \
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
  PROCESSED_OUTBOX_COUNT=$(kubectl exec -n "$NAMESPACE" "$POSTGRES_POD" -- psql -U dispatch -d dispatch -tAc \
    "SELECT COUNT(*) FROM order_outbox WHERE aggregate_id = '$ORDER_ID' AND processed_at IS NOT NULL;")

  DISPATCH_JOB_COUNT=$(kubectl exec -n "$NAMESPACE" "$POSTGRES_POD" -- psql -U dispatch -d dispatch -tAc \
    "SELECT COUNT(*) FROM dispatch_jobs WHERE order_id = '$ORDER_ID';")

  if [[ "$PROCESSED_OUTBOX_COUNT" == "1" && "$DISPATCH_JOB_COUNT" == "1" ]]; then
    break
  fi

  sleep 1
done

if [[ "$PROCESSED_OUTBOX_COUNT" != "1" || "$DISPATCH_JOB_COUNT" != "1" ]]; then
  echo "ERROR: cluster flow did not complete for order_id=$ORDER_ID"
  echo "processed outbox rows: $PROCESSED_OUTBOX_COUNT"
  echo "dispatch job rows: $DISPATCH_JOB_COUNT"
  exit 1
fi

echo "Cluster flow verified for order_id=$ORDER_ID"
kubectl exec -n "$NAMESPACE" "$POSTGRES_POD" -- psql -U dispatch -d dispatch -c \
  "SELECT id, aggregate_id, event_type, processed_at
   FROM order_outbox
   WHERE aggregate_id = '$ORDER_ID';"
echo
kubectl exec -n "$NAMESPACE" "$POSTGRES_POD" -- psql -U dispatch -d dispatch -c \
  "SELECT id, order_id, customer_id, status, region, priority, source_event_id, created_at
   FROM dispatch_jobs
   WHERE order_id = '$ORDER_ID';"
