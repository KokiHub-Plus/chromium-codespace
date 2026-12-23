#!/usr/bin/env bash
set -Eeuo pipefail

DISPLAY="${DISPLAY:-:99}"
NOVNC_PORT="${NOVNC_PORT:-6080}"
RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-${USER}}"
PID_DIR="${RUNTIME_DIR}/chromium-codespace"
failed=0

check_pid() {
  local name="$1"
  local pid_file="$PID_DIR/${name}.pid"
  if [[ -s "$pid_file" ]] && kill -0 "$(cat "$pid_file")" 2>/dev/null; then
    printf '%-10s running (pid %s)\n' "$name" "$(cat "$pid_file")"
  else
    printf '%-10s stopped\n' "$name"
    failed=1
  fi
}

printf 'DISPLAY=%s noVNC=http://localhost:%s\n' "$DISPLAY" "$NOVNC_PORT"
for name in xvfb openbox x11vnc novnc chromium; do check_pid "$name"; done

if curl --silent --show-error --fail --max-time 3 "http://127.0.0.1:${NOVNC_PORT}/vnc.html" >/dev/null 2>&1; then
  echo 'novnc-http running'
else
  echo 'novnc-http unavailable'
  failed=1
fi

exit "$failed"
