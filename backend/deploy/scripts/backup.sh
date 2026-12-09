#!/usr/bin/env bash
# Encrypted daily MySQL + Private Files backup script with offsite upload hook.
# NEVER store the only backup on the same VPS disk as MySQL.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="$(dirname "$SCRIPT_DIR")"
ENV_FILE="${AIEM_ENV_FILE:-$DEPLOY_DIR/.env.production}"
BACKUP_ROOT="${BACKUP_ROOT:-/var/backups/aiem}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "ERROR: Environment file not found: $ENV_FILE" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

if [[ -z "${BACKUP_ENCRYPTION_PASSPHRASE:-}" ]]; then
  echo "ERROR: BACKUP_ENCRYPTION_PASSPHRASE must be set in $ENV_FILE" >&2
  exit 1
fi

mkdir -p "$BACKUP_ROOT"
chmod 700 "$BACKUP_ROOT"

DB_OUT="$BACKUP_ROOT/aiem-db-$STAMP.sql.gz.enc"
CHECKSUM_OUT="$DB_OUT.sha256"

cd "$DEPLOY_DIR"
echo "[backup] Dumping & encrypting MySQL database ($MYSQL_DATABASE)..."
docker compose --env-file "$ENV_FILE" exec -T mysql \
  mysqldump --single-transaction --routines --triggers \
  -u root "-p${MYSQL_ROOT_PASSWORD}" "$MYSQL_DATABASE" \
  | gzip -9 \
  | openssl enc -aes-256-cbc -pbkdf2 -salt -pass env:BACKUP_ENCRYPTION_PASSPHRASE \
  > "$DB_OUT"

sha256sum "$DB_OUT" > "$CHECKSUM_OUT"
SIZE_BYTES="$(stat -c%s "$DB_OUT" 2>/dev/null || wc -c < "$DB_OUT")"
echo "[backup] Created $DB_OUT ($SIZE_BYTES bytes) at $STAMP"

# Offsite copy hook (configure RCLONE_REMOTE or S3 bucket in .env.production)
if [[ -n "${BACKUP_OFFSITE_RCLONE_TARGET:-}" ]]; then
  echo "[backup] Copying encrypted backup offsite to $BACKUP_OFFSITE_RCLONE_TARGET..."
  rclone copy "$DB_OUT" "$BACKUP_OFFSITE_RCLONE_TARGET"
  rclone copy "$CHECKSUM_OUT" "$BACKUP_OFFSITE_RCLONE_TARGET"
else
  echo "WARNING: BACKUP_OFFSITE_RCLONE_TARGET not configured! Copy $DB_OUT offsite immediately." >&2
fi
