#!/usr/bin/env bash
# Verified daily PostgreSQL backup script for self-hosted n8n.
# Example cron (03:15 daily):
#   15 3 * * * /opt/n8n/scripts/backup_postgres.sh >> /var/log/n8n-backup.log 2>&1

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${PROJECT_DIR:-$(dirname "$SCRIPT_DIR")}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/n8n}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"

if [[ -f "${PROJECT_DIR}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${PROJECT_DIR}/.env"
  set +a
fi

DB_NAME="${POSTGRES_DB:-n8n}"
DB_USER="${POSTGRES_USER:-n8n}"
OUT_FILE="${BACKUP_DIR}/n8n_${DB_NAME}_${TIMESTAMP}.sql.gz"

mkdir -p "${BACKUP_DIR}"
chmod 700 "${BACKUP_DIR}"

echo "[$(date -u +%FT%TZ)] Starting PostgreSQL dump for database '${DB_NAME}'..."
cd "${PROJECT_DIR}"

docker compose exec -T postgres \
  pg_dump -U "${DB_USER}" -d "${DB_NAME}" --clean --if-exists --no-owner \
  | gzip -9 > "${OUT_FILE}"

# Verify gzip archive integrity and non-empty payload before rotating old backups
if [[ ! -s "${OUT_FILE}" ]] || ! gzip -t "${OUT_FILE}"; then
  echo "[$(date -u +%FT%TZ)] ERROR: Backup verification failed for ${OUT_FILE}" >&2
  rm -f "${OUT_FILE}"
  exit 1
fi

chmod 600 "${OUT_FILE}"
SIZE_HUMAN="$(du -h "${OUT_FILE}" | awk '{print $1}')"
echo "[$(date -u +%FT%TZ)] Verified backup saved: ${OUT_FILE} (${SIZE_HUMAN})"

# Rotate expired backups only after a verified fresh backup exists
find "${BACKUP_DIR}" -type f -name "n8n_${DB_NAME}_*.sql.gz" -mtime +"${RETENTION_DAYS}" -delete
echo "[$(date -u +%FT%TZ)] Rotation complete (retention: ${RETENTION_DAYS} days)."
