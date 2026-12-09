#!/usr/bin/env bash
set -euo pipefail

DBUS_SOCKET="/tmp/owuis-dbus-session"
KEYRING_PASS="${OPEN_TERMINAL_KEYRING_PASSWORD:-owuis-keyring}"

mkdir -p "${HOME}/.local/share/keyrings" "${HOME}/.gemini"
chmod 700 "${HOME}/.local/share/keyrings"

# Start a persistent session D-Bus at the fixed socket path
rm -f "${DBUS_SOCKET}"
dbus-daemon --session --address="unix:path=${DBUS_SOCKET}" --fork
export DBUS_SESSION_BUS_ADDRESS="unix:path=${DBUS_SOCKET}"

# Initialize and unlock the gnome-keyring secrets daemon headlessly
if ! KEYRING_ENV="$(printf '%s\n' "${KEYRING_PASS}" | gnome-keyring-daemon --unlock --components=secrets 2>/dev/null)"; then
  KEYRING_ENV="$(printf '%s\n' "${KEYRING_PASS}" | gnome-keyring-daemon --start --components=secrets 2>/dev/null || true)"
fi

if [[ -n "${KEYRING_ENV:-}" ]]; then
  while IFS= read -r line; do
    [[ "${line}" == *=* ]] && export "${line}"
  done <<< "${KEYRING_ENV}"
fi

# Ensure a default collection exists so libsecret writes succeed even on a fresh volume
if command -v secret-tool >/dev/null 2>&1; then
  printf 'ok\n' | secret-tool store --label="owuis-init" owuis init >/dev/null 2>&1 || true
fi

if [[ -x /app/entrypoint.sh ]]; then
  exec /app/entrypoint.sh "$@"
fi

exec open-terminal "$@"
