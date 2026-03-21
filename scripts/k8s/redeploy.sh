#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
NAMESPACE="dispatch"

"$ROOT_DIR/scripts/k8s/build-images.sh"
kubectl rollout restart deployment/order-service -n "$NAMESPACE"
kubectl rollout restart deployment/dispatch-go -n "$NAMESPACE"
kubectl rollout restart deployment/dispatch-kt -n "$NAMESPACE"
kubectl rollout status deployment/order-service -n "$NAMESPACE" --timeout=180s
kubectl rollout status deployment/dispatch-go -n "$NAMESPACE" --timeout=180s
kubectl rollout status deployment/dispatch-kt -n "$NAMESPACE" --timeout=180s

echo "Kubernetes app redeploy complete."
