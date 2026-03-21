#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SERVICE="${1:-}"

cd "$ROOT_DIR"

if [[ -n "$SERVICE" ]]; then
  docker compose --profile apps logs --tail=50 "$SERVICE"
else
  docker compose --profile apps logs --tail=50 order-service dispatch-go dispatch-kt
fi
