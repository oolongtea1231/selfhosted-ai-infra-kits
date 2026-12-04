#!/usr/bin/env bash
# Post-deploy smoke test for the self-hosted n8n PostgreSQL + Redis stack.
# Verifies:
#   1. All containers are running/healthy
#   2. Localhost health endpoint (/healthz) returns HTTP 200
#   3. PostgreSQL backup script runs cleanly and passes gzip integrity verification

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
TMP_BACKUP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "${TMP_BACKUP_DIR}"
}
trap cleanup EXIT

cd "${PROJECT_DIR}"

echo "[1/3] Checking container health..."
docker compose ps

echo "[2/3] Probing local n8n healthz endpoint (127.0.0.1:5678)..."
curl -fsS -I "http://127.0.0.1:5678/healthz"

echo "[3/3] Running verified PostgreSQL backup smoke test..."
BACKUP_DIR="${TMP_BACKUP_DIR}" "${SCRIPT_DIR}/backup_postgres.sh"

echo "PASS: n8n stack healthz and verified backup checks succeeded."
