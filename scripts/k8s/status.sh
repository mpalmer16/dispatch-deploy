#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-dispatch}"

kubectl get all -n "$NAMESPACE"
