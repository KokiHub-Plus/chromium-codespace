#!/usr/bin/env bash
set -Eeuo pipefail

DISPLAY="${DISPLAY:-:99}"
VNC_PORT="${VNC_PORT:-5900}"
NOVNC_PORT="${NOVNC_PORT:-6080}"
RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-${USER}}"
PID_DIR="${RUNTIME_DIR}/chromium-codespace"
mkdir -p "$PID_DIR"
chmod 700 "$RUNTIME_DIR" "$PID_DIR" 2>/dev/null || true

is_running() {
  [[ -s "$1" ]] && kill -0 "$(cat "$1")" 2>/dev/null
}

if is_running "$PID_DIR/xvfb.pid" && is_running "$PID_DIR/x11vnc.pid" && is_running "$PID_DIR/novnc.pid" && is_running "$PID_DIR/chromium.pid"; then
  echo "Chromium/noVNC is already running (DISPLAY=${DISPLAY}, noVNC=localhost:${NOVNC_PORT})"
  exit 0
fi

"$(dirname "$0")/stop-chromium.sh" >/dev/null 2>&1 || true
rm -f "$PID_DIR"/*.pid

Xvfb "$DISPLAY" -screen 0 1280x800x24 -nolisten tcp -ac >"$PID_DIR/xvfb.log" 2>&1 &
echo $! > "$PID_DIR/xvfb.pid"

for _ in {1..50}; do
  [[ -S "/tmp/.X11-unix/X${DISPLAY#:}" ]] && break
  sleep 0.1
done
[[ -S "/tmp/.X11-unix/X${DISPLAY#:}" ]] || { echo "Xvfb did not start" >&2; exit 1; }

DISPLAY="$DISPLAY" openbox --sm-disable >"$PID_DIR/openbox.log" 2>&1 &
echo $! > "$PID_DIR/openbox.pid"

# VNC is localhost-only; only the noVNC HTTP/WebSocket endpoint is forwarded.
DISPLAY="$DISPLAY" x11vnc -display "$DISPLAY" -rfbport "$VNC_PORT" -localhost -forever -shared -nopw -noxdamage -quiet >"$PID_DIR/x11vnc.log" 2>&1 &
echo $! > "$PID_DIR/x11vnc.pid"

NOVNC_PROXY="$(command -v novnc_proxy || true)"
if [[ -z "$NOVNC_PROXY" && -x /usr/share/novnc/utils/novnc_proxy ]]; then
  NOVNC_PROXY=/usr/share/novnc/utils/novnc_proxy
fi
[[ -n "$NOVNC_PROXY" ]] || { echo "novnc_proxy was not found" >&2; exit 1; }

"$NOVNC_PROXY" --vnc "localhost:${VNC_PORT}" --listen "0.0.0.0:${NOVNC_PORT}" >"$PID_DIR/novnc.log" 2>&1 &
echo $! > "$PID_DIR/novnc.pid"

PROFILE_DIR="${CHROMIUM_PROFILE_DIR:-${HOME}/.chromium-codespace}"
mkdir -p "$PROFILE_DIR"
CHROMIUM_BIN="$(command -v chromium || command -v chromium-browser || command -v google-chrome || command -v google-chrome-stable || true)"
if [[ -z "$CHROMIUM_BIN" ]]; then
  echo "Chromium executable was not found (tried chromium, chromium-browser, google-chrome, google-chrome-stable)" >&2
  exit 1
fi

DISPLAY="$DISPLAY" "$CHROMIUM_BIN" \
  --user-data-dir="$PROFILE_DIR" \
  --no-first-run \
  --no-default-browser-check \
  --disable-dev-shm-usage \
  --start-maximized \
  about:blank >"$PID_DIR/chromium.log" 2>&1 &
echo $! > "$PID_DIR/chromium.pid"

sleep 1
"$(dirname "$0")/status-chromium.sh"
