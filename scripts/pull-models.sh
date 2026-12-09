#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

MANIFEST="${1:-${ROOT_DIR}/config/ollama/models.txt}"

if [[ ! -f "${MANIFEST}" ]]; then
  echo "ERROR: Model manifest not found: ${MANIFEST}" >&2
  exit 1
fi

docker compose up -d ollama

echo "Waiting for Ollama to become healthy..."
for _ in $(seq 1 30); do
  if docker compose exec -T ollama ollama list >/dev/null 2>&1; then
    break
  fi
  sleep 2
done

while IFS= read -r raw_line || [[ -n "${raw_line}" ]]; do
  model="${raw_line%%#*}"
  model="$(echo "${model}" | xargs)"
  [[ -z "${model}" ]] && continue
  echo "Pulling Ollama model: ${model}"
  docker compose exec -T ollama ollama pull "${model}"
done < "${MANIFEST}"
