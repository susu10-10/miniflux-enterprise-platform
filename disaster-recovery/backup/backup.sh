#!/usr/bin/env bash
set -euo pipefail

# -----------------------------------------------------------------------------
# backup.sh — Take a custom-format PostgreSQL backup from postgres-0 on kind
# and store it in independent local storage outside the cluster and Git repo.
# -----------------------------------------------------------------------------

# Target Kubernetes namespace, pod, and PostgreSQL identifiers.
NAMESPACE="${NAMESPACE:-miniflux}"
POD="${POD:-postgres-0}"
DB_USER="${DB_USER:-miniflux}"
DB_NAME="${DB_NAME:-miniflux}"

# Independent backup directory in WSL home (outside cluster and Git repo).
BACKUP_DIR="${BACKUP_DIR:-${HOME}/backups}"

# Fail fast if kubectl is missing.
if ! command -v kubectl >/dev/null 2>&1; then
  echo "ERROR: kubectl is not installed or not in PATH." >&2
  exit 1
fi

# Confirm the postgres pod is Running before attempting pg_dump.
POD_PHASE="$(kubectl -n "${NAMESPACE}" get pod "${POD}" -o jsonpath='{.status.phase}' 2>/dev/null || true)"
if [[ "${POD_PHASE}" != "Running" ]]; then
  echo "ERROR: Pod '${POD}' in namespace '${NAMESPACE}' is not Running (phase: '${POD_PHASE:-missing}')." >&2
  exit 1
fi

# Create the backup directory with owner-only permissions (rwx------).
mkdir -p "${BACKUP_DIR}"
chmod 700 "${BACKUP_DIR}"

# Stamp UTC time (used to calculate RPO) and epoch seconds (used for duration).
START_UTC="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
START_EPOCH="$(date +%s)"
TIMESTAMP="$(date -u '+%F-%H%M')"
BACKUP_FILE="${BACKUP_DIR}/miniflux-${TIMESTAMP}.dump"

echo "==> Starting PostgreSQL backup at ${START_UTC}..."
echo "==> Target file: ${BACKUP_FILE}"

# Run pg_dump inside postgres-0 so client and server versions match (PostgreSQL 17).
# -Fc writes PostgreSQL's compressed custom archive format required by pg_restore.
if ! kubectl -n "${NAMESPACE}" exec "${POD}" -- \
  pg_dump -U "${DB_USER}" -d "${DB_NAME}" -Fc > "${BACKUP_FILE}"; then
  rm -f "${BACKUP_FILE}"
  echo "ERROR: pg_dump failed; partial dump removed." >&2
  exit 1
fi

# Verify the dump file exists and is larger than 0 bytes.
if [[ ! -s "${BACKUP_FILE}" ]]; then
  rm -f "${BACKUP_FILE}"
  echo "ERROR: Backup file is empty (0 bytes); removed." >&2
  exit 1
fi

# Restrict dump permissions to owner read/write only (rw-------).
chmod 600 "${BACKUP_FILE}"

# Measure elapsed duration and human-readable file size.
END_EPOCH="$(date +%s)"
DURATION="$((END_EPOCH - START_EPOCH))"
FILE_SIZE="$(du -h "${BACKUP_FILE}" | cut -f1)"

echo "==> Backup succeeded."
echo "    Timestamp (UTC): ${START_UTC}"
echo "    File:            ${BACKUP_FILE}"
echo "    Size:            ${FILE_SIZE}"
echo "    Duration:        ${DURATION}s"
