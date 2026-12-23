#!/usr/bin/env bash
set -Eeuo pipefail

RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-${USER}}"
PID_DIR="${RUNTIME_DIR}/chromium-codespace"

for name in chromium novnc x11vnc openbox xvfb; do
  pid_file="$PID_DIR/${name}.pid"
  if [[ -s "$pid_file" ]]; then
    pid="$(cat "$pid_file")"
    if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
      for _ in {1..20}; do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
      done
      kill -KILL "$pid" 2>/dev/null || true
    fi
    rm -f "$pid_file"
  fi
done

echo "Chromium/noVNC stopped"
