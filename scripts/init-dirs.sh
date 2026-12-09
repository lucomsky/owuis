#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mkdir -p \
  "${ROOT_DIR}/data/openwebui" \
  "${ROOT_DIR}/data/postgres" \
  "${ROOT_DIR}/data/ollama" \
  "${ROOT_DIR}/data/stt" \
  "${ROOT_DIR}/data/open-terminal/gemini" \
  "${ROOT_DIR}/data/open-terminal/keyrings" \
  "${ROOT_DIR}/data/open-terminal/workspace" \
  "${ROOT_DIR}/data/backups/pg"

chmod 700 "${ROOT_DIR}/data/open-terminal/keyrings"

echo "Initialized data directories under ${ROOT_DIR}/data"
