#!/usr/bin/env bash
set -euo pipefail

: "${SERVER_NAME:=Bellwright Server}"
: "${SAVE_FILE:=World}"
: "${MAX_PLAYERS:=8}"
: "${GAME_PORT:=7850}"
: "${QUERY_PORT:=27165}"
: "${PING_PORT:=27265}"
: "${FPS_CAP:=60}"
: "${PLATFORM_MODE:=Crossplay}"
: "${MIST_ADMIN_PORT:=27900}"
: "${USER_DIR:=/data/servers/default}"

if [ -z "${MIST_ADMIN_SECRET:-}" ]; then
  MIST_ADMIN_SECRET="$(openssl rand -hex 32)"
fi
echo "[entrypoint] MIST_ADMIN_SECRET=${MIST_ADMIN_SECRET} (admin on 127.0.0.1:${MIST_ADMIN_PORT}, loopback only)"

export WINEPREFIX=/opt/wineprefix
export WINEDEBUG=-all
export MIST_ADMIN_SECRET MIST_ADMIN_PORT
[ -n "${MIST_SERVER_PASSWORD:-}" ] && export MIST_SERVER_PASSWORD

mkdir -p "${USER_DIR}/Mods" "${USER_DIR}/Saved/SaveGames" "${USER_DIR}/Saved/Logs"

win_path() { printf 'Z:%s' "$(printf '%s' "$1" | sed 's|/|\\|g')"; }
USERDIR_WIN="$(win_path "${USER_DIR}")"
MODSDIR_WIN="$(win_path "${USER_DIR}/Mods")"

cd /opt/bellwright/Bellwright/Binaries/Win64
TS="$(date -u +%Y.%m.%d-%H.%M.%S)"

xvfb-run -a wine "./BellwrightServer-Win64-Shipping.exe" \
  "Karvenia_08?listen?MaxSessionPlayers=${MAX_PLAYERS}" \
  -PlatformMode="${PLATFORM_MODE}" \
  -ServerName="${SERVER_NAME}" \
  -SaveFile="${SAVE_FILE}" \
  -UserDir="${USERDIR_WIN}" \
  -ModsDir="${MODSDIR_WIN}" \
  -Port="${GAME_PORT}" \
  -QueryPort="${QUERY_PORT}" \
  -PingPort="${PING_PORT}" \
  -ServerFpsCap="${FPS_CAP}" \
  -nullrhi \
  -unattended \
  -LOG="Bellwright-${TS}.log" &
SERVER_PID=$!

admin_shutdown() {
  exec 3<>"/dev/tcp/127.0.0.1/${MIST_ADMIN_PORT}" 2>/dev/null || return 1
  printf '{"secret":"%s"}\n' "${MIST_ADMIN_SECRET}" >&3
  read -r -t 5 -u 3 _ || true
  printf '{"id":1,"cmd":"shutdown"}\n' >&3
  read -r -t 5 -u 3 _ || true
  exec 3>&- 3<&- 2>/dev/null || true
}

cleanup() {
  echo "[entrypoint] Shutting down Bellwright server..."
  if ! admin_shutdown; then
    kill -TERM "${SERVER_PID}" 2>/dev/null || true
  fi
  for _ in $(seq 1 30); do
    kill -0 "${SERVER_PID}" 2>/dev/null || break
    sleep 1
  done
  kill -KILL "${SERVER_PID}" 2>/dev/null || true
  wineserver -w 2>/dev/null || true
}

trap cleanup TERM INT

wait "${SERVER_PID}" || true
wineserver -w 2>/dev/null || true
