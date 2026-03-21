#!/usr/bin/env bash
set -euo pipefail

NODE_NAMES=$(kubectl get nodes -o name | sed 's|node/||')

if [[ -z "${NODE_NAMES}" ]]; then
  echo "ERROR: no Kubernetes nodes found in the current kubectl context"
  exit 1
fi

IMAGES=(
  "dispatch-rs/order-service:dev"
  "dispatch/dispatch-go:dev"
  "dispatch/dispatch-kt:dev"
  "postgres:16"
  "apache/kafka:3.9.1"
)

for image in "${IMAGES[@]}"; do
  echo "Loading ${image} into cluster nodes..."
  for node in ${NODE_NAMES}; do
    docker save "${image}" | docker exec -i "${node}" ctr -n k8s.io images import -
  done
done

echo "Cluster image preload complete."
