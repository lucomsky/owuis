#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

AUTO_YES=false
SKIP_MODELS=false
for arg in "$@"; do
  case "${arg}" in
    -y|--yes) AUTO_YES=true ;;
    --skip-models) SKIP_MODELS=true ;;
    *)
      echo "Usage: $0 [-y|--yes] [--skip-models]" >&2
      exit 1
      ;;
  esac
done

if [[ -f "${ROOT_DIR}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${ROOT_DIR}/.env"
  set +a
else
  echo "ERROR: ${ROOT_DIR}/.env not found." >&2
  exit 1
fi

PG_USER="${POSTGRES_USER:-openwebui}"
PG_DB="${POSTGRES_DB:-openwebui}"
DUMP_FILE="${ROOT_DIR}/data/backups/pg/openwebui.dump"
MODELS_BACKUP="${ROOT_DIR}/data/backups/ollama-models.txt"

if [[ ! -f "${DUMP_FILE}" ]]; then
  echo "ERROR: Backup dump not found: ${DUMP_FILE}" >&2
  exit 1
fi

if [[ "${AUTO_YES}" != "true" ]]; then
  echo "WARNING: This will overwrite database '${PG_DB}' from ${DUMP_FILE}."
  read -r -p "Continue? [y/N] " reply
  if [[ ! "${reply}" =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
  fi
fi

"${ROOT_DIR}/scripts/init-dirs.sh"

# Stop app containers writing to the DB during restore
docker compose stop open-webui litellm stt >/dev/null 2>&1 || true
docker compose up -d postgres

echo "Waiting for PostgreSQL to become ready..."
for _ in $(seq 1 30); do
  if docker compose exec -T postgres pg_isready -U "${PG_USER}" -d "${PG_DB}" >/dev/null 2>&1; then
    break
  fi
  sleep 2
done

echo "Ensuring pgvector extension and restoring ${DUMP_FILE}..."
docker compose exec -T postgres psql -U "${PG_USER}" -d "${PG_DB}" -v ON_ERROR_STOP=1 \
  -c "CREATE EXTENSION IF NOT EXISTS vector;"

docker compose exec -T postgres pg_restore \
  -U "${PG_USER}" \
  -d "${PG_DB}" \
  --clean \
  --if-exists \
  --no-owner \
  --no-privileges \
  < "${DUMP_FILE}"

if [[ "${SKIP_MODELS}" != "true" && -s "${MODELS_BACKUP}" ]]; then
  echo "Re-pulling Ollama models from ${MODELS_BACKUP}..."
  "${ROOT_DIR}/scripts/pull-models.sh" "${MODELS_BACKUP}"
fi

echo "Starting full stack..."
docker compose up -d
echo "Restore complete."
