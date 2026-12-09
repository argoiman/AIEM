#!/usr/bin/env bash
# Isolated backup restore verification drill (OBSERVABILITY-RUNBOOK.md §7).
# Usage: ./scripts/restore-check.sh /var/backups/aiem/aiem-db-YYYYMMDDTHHMMSSZ.sql.gz.enc
set -euo pipefail

BACKUP_FILE="${1:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="${AIEM_ENV_FILE:-$DEPLOY_DIR/.env.production}"

if [[ -z "$BACKUP_FILE" || ! -f "$BACKUP_FILE" ]]; then
  echo "Usage: $0 <path-to-encrypted-backup.sql.gz.enc>" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

START_TS="$(date +%s)"
CONTAINER_NAME="aiem-restore-drill-$$"

cleanup() {
  docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
}
trap cleanup EXIT

if [[ -f "${BACKUP_FILE}.sha256" ]]; then
  echo "[restore-check] Verifying SHA-256 checksum..."
  sha256sum -c "${BACKUP_FILE}.sha256"
fi

echo "[restore-check] Launching isolated MySQL 8.4 container..."
docker run -d --name "$CONTAINER_NAME" \
  -e MYSQL_ROOT_PASSWORD=drillroot \
  -e MYSQL_DATABASE=aiem_drill \
  mysql:8.4 >/dev/null

until docker exec "$CONTAINER_NAME" mysqladmin ping -h 127.0.0.1 -u root -pdrillroot --silent; do
  sleep 2
done

echo "[restore-check] Decrypting and restoring backup..."
openssl enc -d -aes-256-cbc -pbkdf2 -pass env:BACKUP_ENCRYPTION_PASSPHRASE -in "$BACKUP_FILE" \
  | gunzip \
  | docker exec -i "$CONTAINER_NAME" mysql -u root -pdrillroot aiem_drill

echo "[restore-check] Running table integrity checks..."
docker exec "$CONTAINER_NAME" mysql -u root -pdrillroot aiem_drill \
  -e "SELECT COUNT(*) AS users_count FROM users; SELECT COUNT(*) AS projects_count FROM projects;"

END_TS="$(date +%s)"
echo "[restore-check] PASSED in $((END_TS - START_TS))s. Cleaning up isolated container."
