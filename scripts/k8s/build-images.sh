#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

echo "Building order-service image..."
docker build -t dispatch/order-service:dev "$ROOT_DIR/dispatch"

echo "Building dispatch-go image..."
docker build -t dispatch/dispatch-go:dev "$ROOT_DIR/dispatch-go"

echo "Building dispatch-kt image..."
docker build -t dispatch/dispatch-kt:dev "$ROOT_DIR/dispatch-kt"

echo "Loading images into cluster nodes..."
bash "$ROOT_DIR/scripts/k8s/load-images.sh"

echo "Image build and preload complete."
