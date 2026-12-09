#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

if [[ -f "${ROOT_DIR}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${ROOT_DIR}/.env"
  set +a
else
  echo "ERROR: ${ROOT_DIR}/.env not found. Copy .env.example to .env first." >&2
  exit 1
fi

PG_USER="${POSTGRES_USER:-openwebui}"
PG_DB="${POSTGRES_DB:-openwebui}"
BACKUP_DIR="${ROOT_DIR}/data/backups"
PG_BACKUP_DIR="${BACKUP_DIR}/pg"

mkdir -p "${PG_BACKUP_DIR}"

# 1. Consistent PostgreSQL logical dump (custom format + cluster globals)
if [[ -n "$(docker compose ps --status running -q postgres 2>/dev/null)" ]]; then
  echo "Dumping PostgreSQL database '${PG_DB}'..."
  docker compose exec -T postgres pg_dump -U "${PG_USER}" -d "${PG_DB}" -Fc --no-owner \
    > "${PG_BACKUP_DIR}/openwebui.dump.tmp"
  mv -f "${PG_BACKUP_DIR}/openwebui.dump.tmp" "${PG_BACKUP_DIR}/openwebui.dump"

  docker compose exec -T postgres pg_dumpall -U "${PG_USER}" --globals-only \
    > "${PG_BACKUP_DIR}/globals.sql.tmp"
  mv -f "${PG_BACKUP_DIR}/globals.sql.tmp" "${PG_BACKUP_DIR}/globals.sql"
  echo "PostgreSQL dump written to ${PG_BACKUP_DIR}/openwebui.dump"
else
  echo "WARNING: postgres container is not running; skipping live pg_dump." >&2
fi

# 2. Record pulled Ollama model tags so weights can be re-pulled on restore
if [[ -n "$(docker compose ps --status running -q ollama 2>/dev/null)" ]]; then
  docker compose exec -T ollama ollama list \
    | awk 'NR > 1 && $1 != "" { print $1 }' \
    | sort -u \
    > "${BACKUP_DIR}/ollama-models.txt.tmp"
  mv -f "${BACKUP_DIR}/ollama-models.txt.tmp" "${BACKUP_DIR}/ollama-models.txt"
  echo "Saved Ollama model manifest to ${BACKUP_DIR}/ollama-models.txt"
fi

# 3. Record configured STT model
printf '%s\n' "${STT_MODEL:-Systran/faster-whisper-small}" > "${BACKUP_DIR}/stt-model.txt"
