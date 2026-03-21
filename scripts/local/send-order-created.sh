#!/usr/bin/env bash
set -euo pipefail

KAFKA_CONTAINER="dispatch-kafka"
TOPIC_NAME="orders.created"

EVENT_ID="${1:-11111111-1111-1111-1111-111111111111}"
ORDER_ID="${2:-22222222-2222-2222-2222-222222222222}"
CUSTOMER_ID="${3:-cust_123}"
TOTAL_CENTS="${4:-2500}"
STATUS="${5:-created}"
OCCURRED_AT="${6:-2026-03-18T10:15:30Z}"

MESSAGE=$(cat <<JSON
{"eventId":"$EVENT_ID","eventType":"order.created","occurredAt":"$OCCURRED_AT","payload":{"orderId":"$ORDER_ID","customerId":"$CUSTOMER_ID","totalCents":$TOTAL_CENTS,"status":"$STATUS"}}
JSON
)

echo "Sending message to topic $TOPIC_NAME..."
echo "$MESSAGE" | docker exec -i "$KAFKA_CONTAINER" /opt/kafka/bin/kafka-console-producer.sh \
  --topic "$TOPIC_NAME" \
  --bootstrap-server localhost:9092

echo "Message sent."
echo "eventId=$EVENT_ID"
echo "orderId=$ORDER_ID"
