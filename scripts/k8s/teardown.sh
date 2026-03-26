#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-dispatch}"

kubectl delete namespace "$NAMESPACE" --ignore-not-found=true
