#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

cd "$ROOT_DIR"

echo "Ensuring local infrastructure, topics, and migrations are ready..."
"$ROOT_DIR/scripts/local/setup.sh"

docker compose --profile apps up -d --build order-service dispatch-go dispatch-kt

echo "Waiting for order-service..."
for _ in {1..30}; do
  if curl -fsS http://localhost:3000/health >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

if ! curl -fsS http://localhost:3000/health >/dev/null 2>&1; then
  echo "ERROR: order-service did not become reachable on http://localhost:3000"
  exit 1
fi

echo "Waiting for dispatch-go..."
for _ in {1..30}; do
  if docker compose logs --no-color dispatch-go 2>/dev/null | grep -q "relay started:"; then
    break
  fi
  sleep 1
done

if ! docker compose logs --no-color dispatch-go 2>/dev/null | grep -q "relay started:"; then
  echo "ERROR: dispatch-go did not report startup"
  exit 1
fi

echo "Waiting for dispatch-kt..."
for _ in {1..120}; do
  if docker compose ps dispatch-kt 2>/dev/null | grep -q "Up"; then
    break
  fi
  sleep 1
done

if ! docker compose ps dispatch-kt 2>/dev/null | grep -q "Up"; then
  echo "ERROR: dispatch-kt container is not running"
  exit 1
fi

for _ in {1..120}; do
  if docker compose logs --no-color dispatch-kt 2>/dev/null | grep -Eq "Started DispatchKtApplication|Subscribed to topic\(s\): orders.created"; then
    break
  fi
  sleep 1
done

if ! docker compose logs --no-color dispatch-kt 2>/dev/null | grep -Eq "Started DispatchKtApplication|Subscribed to topic\(s\): orders.created"; then
  echo "dispatch-kt container is running, but the expected startup log line was not observed yet"
fi

echo "Local application stack is running."
docker compose --profile apps ps order-service dispatch-go dispatch-kt
