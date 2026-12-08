#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------- config ---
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

# Game installation
INSTALL_DIR="${INSTALL_DIR:-/opt/bellwright}"
STEAMCMD_BIN="${STEAMCMD_BIN:-/home/steam/steamcmd/steamcmd.sh}"
STEAM_APP_ID="${STEAM_APP_ID:-4664430}"
PULL_UPDATES="${PULL_UPDATES:-0}"        # 1/true/yes: run steamcmd app_update on every start
VALIDATE_ON_UPDATE="${VALIDATE_ON_UPDATE:-0}"  # 1: also file-validate (slow)

SERVER_EXE="${INSTALL_DIR}/Bellwright/Binaries/Win64/BellwrightServer-Win64-Shipping.exe"

is_true() {
  case "${1:-}" in 1|true|TRUE|True|yes|YES|Yes|on|ON|On) return 0 ;; *) return 1 ;; esac
}

game_installed() { [ -f "${SERVER_EXE}" ]; }

run_steam_update() {
  local args=(
    "+@sSteamCmdForcePlatformType" windows
    "+force_install_dir" "${INSTALL_DIR}"
    "+login" anonymous
    "+app_update" "${STEAM_APP_ID}"
  )
  if is_true "${VALIDATE_ON_UPDATE}"; then
    args+=(validate)
  fi
  args+=("+quit")
  echo "[entrypoint] SteamCMD: ${args[*]}"
  "${STEAMCMD_BIN}" "${args[@]}"
}

# ------------------------------------------------- fetch/update the game ---
if game_installed; then
  if is_true "${PULL_UPDATES}"; then
    echo "[entrypoint] PULL_UPDATES=1 - checking Steam for updates"
    if ! run_steam_update; then
      echo "[entrypoint] WARNING: Steam update failed; starting with existing files" >&2
    fi
  else
    echo "[entrypoint] Using installed game (set PULL_UPDATES=1 to check Steam on every start)"
  fi
else
  echo "[entrypoint] No game found in ${INSTALL_DIR} - downloading (first start, this takes a while)"
  run_steam_update   # deliberately hard-fails: no game files -> no server
fi

# ------------------------------------------------------------ server env ---
if [ -z "${MIST_ADMIN_SECRET:-}" ]; then
  MIST_ADMIN_SECRET="$(openssl rand -hex 32)"
fi
echo "[entrypoint] MIST_ADMIN_SECRET=${MIST_ADMIN_SECRET} (admin on 127.0.0.1:${MIST_ADMIN_PORT}, loopback only)"

export WINEPREFIX=/opt/wineprefix
export WINEDEBUG=-all
export MIST_ADMIN_SECRET MIST_ADMIN_PORT
if [ -n "${MIST_SERVER_PASSWORD:-}" ]; then export MIST_SERVER_PASSWORD; fi

mkdir -p "${USER_DIR}/Mods" "${USER_DIR}/Saved/SaveGames" "${USER_DIR}/Saved/Logs"

win_path() { printf 'Z:%s' "$(printf '%s' "$1" | sed 's|/|\\|g')"; }
USERDIR_WIN="$(win_path "${USER_DIR}")"
MODSDIR_WIN="$(win_path "${USER_DIR}/Mods")"

cd "${INSTALL_DIR}/Bellwright/Binaries/Win64"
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
