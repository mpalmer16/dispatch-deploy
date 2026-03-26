#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
K8S_DIR="$ROOT_DIR/k8s"
NAMESPACE="dispatch"

"$ROOT_DIR/scripts/k8s/build-images.sh"

kubectl apply -k "$K8S_DIR"

kubectl wait --for=condition=ready pod -l app=postgres -n "$NAMESPACE" --timeout=180s
kubectl wait --for=condition=ready pod -l app=kafka -n "$NAMESPACE" --timeout=180s
kubectl wait --for=condition=complete job/kafka-topic-init -n "$NAMESPACE" --timeout=180s
kubectl wait --for=condition=complete job/dispatch-migrate -n "$NAMESPACE" --timeout=180s
kubectl wait --for=condition=available deployment/order-service -n "$NAMESPACE" --timeout=180s
kubectl wait --for=condition=available deployment/dispatch-go -n "$NAMESPACE" --timeout=180s
kubectl wait --for=condition=available deployment/dispatch-kt -n "$NAMESPACE" --timeout=180s

echo "Kubernetes deployment is ready."
