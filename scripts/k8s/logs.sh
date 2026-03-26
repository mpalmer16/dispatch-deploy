#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-dispatch}"
WORKLOAD="${1:-}"

if [[ -n "$WORKLOAD" ]]; then
  kubectl logs -n "$NAMESPACE" "$WORKLOAD" --tail=100
else
  kubectl logs deployment/order-service -n "$NAMESPACE" --tail=100
  kubectl logs deployment/dispatch-go -n "$NAMESPACE" --tail=100
  kubectl logs deployment/dispatch-kt -n "$NAMESPACE" --tail=100
fi
