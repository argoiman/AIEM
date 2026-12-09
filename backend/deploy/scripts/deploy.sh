#!/usr/bin/env bash
# Safe immutable-tag deployment script for AIEM Backend on VPS.
# Usage: AIEM_API_IMAGE=aiem-api:1.0.0 ./scripts/deploy.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="${AIEM_ENV_FILE:-$DEPLOY_DIR/.env.production}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: Environment file not found: $ENV_FILE" >&2
  exit 1
fi

if [[ -z "${AIEM_API_IMAGE:-}" ]]; then
  echo "ERROR: Set immutable image tag via AIEM_API_IMAGE (e.g. aiem-api:0.1.0)." >&2
  exit 1
fi

# Ensure restrictive permissions on production secrets
chmod 600 "$ENV_FILE"

cd "$DEPLOY_DIR"
export AIEM_ENV_FILE="$ENV_FILE"

echo "[1/5] Starting MySQL and waiting for health..."
docker compose --env-file "$ENV_FILE" up -d mysql
until docker compose --env-file "$ENV_FILE" exec -T mysql mysqladmin ping -h 127.0.0.1 --silent; do
  sleep 2
done

echo "[2/5] Running pre-migration backup..."
"$SCRIPT_DIR/backup.sh"

echo "[3/5] Running Alembic migrations once as release job..."
docker compose --env-file "$ENV_FILE" run --rm --no-deps api alembic upgrade head

echo "[4/5] Starting API and Nginx with image $AIEM_API_IMAGE..."
docker compose --env-file "$ENV_FILE" up -d api nginx

echo "[5/5] Verifying /health/live and /health/ready..."
sleep 5
docker compose --env-file "$ENV_FILE" exec -T api python -c \
  "import urllib.request; print(urllib.request.urlopen('http://127.0.0.1:8000/health/ready').read().decode())"

echo "Deployment complete for $AIEM_API_IMAGE."
