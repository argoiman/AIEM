#!/usr/bin/env bash
# Safe application-only rollback to a previous known-good immutable image tag.
# Usage: ./scripts/rollback.sh aiem-api:0.1.0
set -euo pipefail

PREVIOUS_IMAGE="${1:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="${AIEM_ENV_FILE:-$DEPLOY_DIR/.env.production}"

if [[ -z "$PREVIOUS_IMAGE" ]]; then
  echo "Usage: $0 <previous-known-good-image-tag>" >&2
  exit 1
fi

cd "$DEPLOY_DIR"
export AIEM_API_IMAGE="$PREVIOUS_IMAGE"
export AIEM_ENV_FILE="$ENV_FILE"

echo "[rollback] Reverting API container to $PREVIOUS_IMAGE (DB volume untouched)..."
echo "NOTE: Do NOT run destructive Alembic downgrade blindly after production writes."
docker compose --env-file "$ENV_FILE" up -d api nginx

sleep 5
docker compose --env-file "$ENV_FILE" exec -T api python -c \
  "import urllib.request; print(urllib.request.urlopen('http://127.0.0.1:8000/health/ready').read().decode())"

echo "[rollback] Completed successfully to $PREVIOUS_IMAGE."
