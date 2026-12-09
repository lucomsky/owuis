# owuis

CPU-only **OpenWebUI** stack running in Docker Compose with **PostgreSQL + pgvector**, **Ollama**, **LiteLLM** (stateless YAML proxy), and **Speaches** (local CPU Speech-to-Text), structured for clean **BorgBackup / Vorta** backups.

See [REQUIREMENTS.md](REQUIREMENTS.md) for architecture details.

## Quick Start

1. **Create `.env` and set secrets:**
   ```bash
   cp .env.example .env
   ```
   Generate strong values for `WEBUI_SECRET_KEY`, `POSTGRES_PASSWORD`, and `LITELLM_MASTER_KEY`.

2. **Initialize bind-mount directories (avoids root-owned container dirs):**
   ```bash
   ./scripts/init-dirs.sh
   ```

3. **Start the stack:**
   ```bash
   docker compose up -d
   ```

4. **Pull local Ollama models (optional):**
   Edit `config/ollama/models.txt` or pull interactively:
   ```bash
   docker compose exec ollama ollama pull llama3.2:3b
   ```

5. **Open OpenWebUI:**
   Visit `http://127.0.0.1:3000` (all services bind exclusively to `127.0.0.1`).

> **Note on STT:** The first voice transcription triggers `speaches` to download `STT_MODEL` (`Systran/faster-whisper-small` by default) into `./data/stt/`.

## Adding External API Keys (LiteLLM)

LiteLLM runs statelessly using `config/litellm/config.yaml` and `.env`:

1. Add your provider key to `.env` (e.g., `OPENAI_API_KEY=...`, `ANTHROPIC_API_KEY=...`, `GEMINI_API_KEY=...`, `OPENROUTER_API_KEY=...`).
2. Uncomment or add the corresponding model block in `config/litellm/config.yaml` using `os.environ/YOUR_KEY_NAME`.
3. Restart LiteLLM:
   ```bash
   docker compose restart litellm
   ```

## Host-Side `agy acp` Integration (Open Terminal)

`open-webui` is pre-wired via `TERMINAL_SERVER_CONNECTIONS` and `host.docker.internal` to connect to a host-side `open-terminal` process exposing `agy acp`:

1. Set a strong `OPEN_TERMINAL_API_KEY` in `.env` (leave `OPEN_TERMINAL_HOST` empty to auto-bind only to the Docker bridge gateway IP instead of `0.0.0.0`).
2. Start the host bridge in a terminal:
   ```bash
   ./scripts/open-terminal.sh
   ```
   Or install the optional systemd user service from `config/systemd/owuis-open-terminal.service`.
3. In OpenWebUI, select the **Antigravity** agent from the model picker (or inspect the connection under **Admin Settings -> Integrations -> Open Terminal**). Set `OPEN_TERMINAL_ENABLED=false` in `.env` if you do not want this integration active.

## Backup with Vorta (BorgBackup)

A ready-to-import Vorta profile is provided at `backup/vorta-profile.json`.

### Import into Vorta

1. Open **Vorta** -> **Profile menu (next to profile dropdown)** -> **Import from file...**
2. Select `backup/vorta-profile.json`.
   - **Important:** Uncheck **Overwrite existing settings** if you want to keep your current global Vorta preferences.
   - If you cloned this repo to a different path, regenerate the profile first:
     ```bash
     ./scripts/generate-vorta-profile.sh
     ```
3. In Vorta's **Repository** tab, select an existing Borg repository or initialize a new one.

### What Gets Backed Up vs. Excluded

- **Pre-backup hook (`scripts/backup-pre.sh`):**
  - Atomically dumps PostgreSQL (`pg_dump -Fc` + `pg_dumpall --globals-only`) into `data/backups/pg/`.
  - Snapshots pulled Ollama model tags into `data/backups/ollama-models.txt`.
- **Included in Borg:** `docker-compose.yml`, `.env`, `config/`, `scripts/`, `data/openwebui/`, `data/backups/`.
- **Excluded from Borg:** `data/postgres/` (live PGDATA), `data/ollama/` (LLM weights), `data/stt/` (Whisper weights).

## Restore

1. Extract the Borg archive back to the project directory (via Vorta **Archives -> Extract** or `borg extract`).
2. Restore the PostgreSQL database and re-pull Ollama models:
   ```bash
   ./scripts/restore.sh
   ```
   Use `--skip-models` if you prefer to re-pull models manually later.
