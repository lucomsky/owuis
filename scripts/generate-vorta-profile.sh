#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_FILE="${1:-${ROOT_DIR}/backup/vorta-profile.json}"
NOW_TS="$(date -u '+%Y-%m-%d %H:%M:%S.000000')"

mkdir -p "$(dirname "${OUT_FILE}")"

ROOT_DIR="${ROOT_DIR}" NOW_TS="${NOW_TS}" OUT_FILE="${OUT_FILE}" python3 - <<'PY'
import json
import os

root_dir = os.environ["ROOT_DIR"]
now_ts = os.environ["NOW_TS"]
out_file = os.environ["OUT_FILE"]

exclude_patterns = "\n".join(
    [
        f"{root_dir}/data/postgres",
        f"{root_dir}/data/ollama",
        f"{root_dir}/data/stt",
        f"{root_dir}/data/backups/pg/*.tmp",
    ]
)

profile = {
    "id": 1,
    "name": "owuis",
    "added_at": now_ts,
    "repo": None,
    "ssh_key": None,
    "compression": "zstd,3",
    "exclude_patterns": exclude_patterns,
    "exclude_if_present": ".nobackup",
    "schedule_mode": "fixed",
    "schedule_interval_count": 1,
    "schedule_interval_unit": "days",
    "schedule_fixed_hour": 3,
    "schedule_fixed_minute": 30,
    "schedule_interval_hours": 24,
    "schedule_interval_minutes": 0,
    "schedule_make_up_missed": True,
    "validation_on": True,
    "validation_weeks": 3,
    "prune_on": True,
    "prune_hour": 24,
    "prune_day": 7,
    "prune_week": 4,
    "prune_month": 6,
    "prune_year": 2,
    "prune_keep_within": "10H",
    "new_archive_name": "owuis-{hostname}-{now:%Y-%m-%d-%H%M%S}",
    "prune_prefix": "owuis-{hostname}-",
    "pre_backup_cmd": f"{root_dir}/scripts/backup-pre.sh",
    "post_backup_cmd": "",
    "dont_run_on_metered_networks": False,
    "SourceFileModel": [
        {
            "dir": root_dir,
            "dir_size": -1,
            "dir_files_count": -1,
            "path_isdir": True,
            "profile": 1,
            "added_at": now_ts,
        }
    ],
    "SchemaVersion": {
        "id": 1,
        "version": 20,
        "changed_at": now_ts,
    },
    "WifiSettingModel": [],
    "SettingsModel": [],
}

with open(out_file, "w", encoding="utf-8") as f:
    json.dump(profile, f, indent=4)
    f.write("\n")

print(f"Wrote Vorta profile to {out_file}")
PY
