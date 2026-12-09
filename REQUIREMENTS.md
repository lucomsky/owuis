# Requirements: OpenWebUI Local Stack (owuis)

## 1. Goal

Provide a self-hosted **OpenWebUI** stack managed via **Docker Compose** with CPU-only local LLM inference, unified model routing, vector storage, local speech-to-text, and a clean filesystem layout designed for reliable, space-efficient backups with **BorgBackup / Vorta**.

---

## 2. Core Services

| Service | Purpose | Notes |
| --- | --- | --- |
| **OpenWebUI** | Web interface, chat history, RAG, user management | Connected to Postgres, pgvector, LiteLLM, Ollama, and local STT. |
| **PostgreSQL + pgvector** | Primary relational DB and vector store | Replaces default SQLite & ChromaDB. Stores OpenWebUI app data and RAG embeddings. |
| **Ollama** | Local LLM runtime (CPU-only) | Serves local models on CPU. |
| **LiteLLM** | Stateless OpenAI-compatible LLM proxy | Configured via YAML (`config/litellm/config.yaml`) + `.env` API keys for external providers and optional Ollama routing. |
| **Local STT** | Local speech-to-text recognition (CPU-only) | `speaches` (`faster-whisper` CPU) exposing `/v1/audio/transcriptions` wired into OpenWebUI. |
| **Host Open Terminal (optional)** | Host-side ACP bridge for `agy acp` | Runs on the host via `uvx open-terminal` bound to the Docker `host-gateway` IP, exposing `agy acp` into OpenWebUI. |

---

## 3. Functional Requirements

1. **Single-command lifecycle**
   - Entire stack starts, stops, and updates via `docker compose`.
   - All secrets, ports, model names, and external provider API keys are configured via `.env` (with a committed `.env.example`).
2. **Database & Vector Consolidation**
   - OpenWebUI uses PostgreSQL (`DATABASE_URL`) and pgvector (`VECTOR_DB=pgvector`) instead of embedded SQLite/Chroma.
   - Initialization SQL enables `CREATE EXTENSION IF NOT EXISTS vector;`.
3. **LLM Routing & External API Keys**
   - LiteLLM runs statelessly using `config/litellm/config.yaml` (no LiteLLM database required).
   - External provider API keys (`OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `GEMINI_API_KEY`, `OPENROUTER_API_KEY`, etc.) are stored in `.env` and referenced in YAML via `os.environ/<VAR>`.
   - Local Ollama models are available directly in OpenWebUI (or optionally routed through LiteLLM).
4. **Local Speech-to-Text**
   - Voice input in OpenWebUI transcribes locally via `speaches` (`latest-cpu`) with no external cloud dependency.
   - Whisper model and CPU compute settings are configurable via `.env`.

---

## 4. Borg / Vorta Backup & Restore Requirements

The stack is **Borg/Vorta-friendly by design**: predictable host paths, consistent database dumps, and small deduplicated backups.

1. **Consolidated Bind Mounts**
   - All runtime data lives under `./data/`:
     - `./data/openwebui/` — OpenWebUI uploads, files, plugins, static state (**backed up**)
     - `./data/postgres/` — Live PostgreSQL data files (**excluded** from Borg)
     - `./data/backups/pg/` — Consistent `pg_dump` / `pg_dumpall` output (**backed up**)
     - `./data/backups/ollama-models.txt` — List of pulled Ollama models for restore (**backed up**)
     - `./data/ollama/` — Downloaded LLM weights (**excluded** from Borg)
     - `./data/stt/` — Downloaded Whisper/HF model weights (**excluded** from Borg)
     - `./config/`, `.env`, `docker-compose.yml`, `scripts/` — Declarative config (**backed up**)
2. **Vorta Integration**
   - Provide an importable Vorta profile JSON (`backup/vorta-profile.json`, plus `scripts/generate-vorta-profile.sh` to regenerate for any host path).
   - Configure Vorta `pre_backup_cmd` to run `scripts/backup-pre.sh` (atomic `pg_dump` + globals dump + Ollama model list snapshot) and `exclude_patterns` to skip `data/postgres`, `data/ollama`, and `data/stt`.
3. **Reproducible Restore**
   - Provide `scripts/restore.sh` to restore PostgreSQL dumps from `./data/backups/pg/` and re-pull Ollama models from `./data/backups/ollama-models.txt`.

---

## 5. Confirmed Architecture Decisions

1. **Hardware:** CPU-only (`speaches:latest-cpu`, standard `ollama/ollama`, no GPU reservation blocks).
2. **Exposure:** Host ports bound exclusively to `127.0.0.1` (`127.0.0.1:3000` for OpenWebUI by default; optional localhost ports for LiteLLM/Ollama/STT).
3. **Borg workflow:** Importable Vorta JSON profile (`backup/vorta-profile.json`) calling `scripts/backup-pre.sh`.
4. **Model weights:** Excluded from Borg backups (`data/ollama`, `data/stt`); model list saved for re-pull on restore.
5. **LiteLLM mode:** Stateless YAML (`config/litellm/config.yaml`) referencing `.env` API keys for external connections.
