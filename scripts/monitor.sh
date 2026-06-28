#!/usr/bin/env bash

set -u

APP_PATTERN="${APP_PATTERN:-agent-app-linux-arm64}"
APP_PORT="${AGENT_PORT:-15034}"
LOG_DIR="${AGENT_LOG_DIR:-/var/log/agent-app}"
LOG_FILE="${LOG_DIR}/monitor.log"
MAX_LOG_SIZE=$((10 * 1024 * 1024))
MAX_LOG_FILES=10

timestamp() {
  date '+%Y-%m-%d %H:%M:%S'
}

rotate_logs() {
  [ -f "$LOG_FILE" ] || return 0

  local size
  size=$(stat -c%s "$LOG_FILE" 2>/dev/null || echo 0)

  if [ "$size" -lt "$MAX_LOG_SIZE" ]; then
    return 0
  fi

  local i
  for ((i=MAX_LOG_FILES-1; i>=1; i--)); do
    if [ -f "${LOG_FILE}.${i}" ]; then
      mv "${LOG_FILE}.${i}" "${LOG_FILE}.$((i+1))"
    fi
  done

  mv "$LOG_FILE" "${LOG_FILE}.1"
  : > "$LOG_FILE"
}

get_cpu_usage() {
  top -bn1 | awk '/Cpu\(s\)/ {print 100 - $8}'
}

get_mem_usage() {
  free | awk '/Mem:/ {printf "%.1f", ($3/$2)*100}'
}

get_disk_usage() {
  df / | awk 'NR==2 {gsub("%","",$5); print $5}'
}

check_firewall() {
  if [ -r /etc/ufw/ufw.conf ]; then
    if grep -q "^ENABLED=yes" /etc/ufw/ufw.conf; then
      echo "Firewall UFW... [OK]"
    else
      echo "[WARNING] Firewall UFW is inactive"
    fi
  elif command -v firewall-cmd >/dev/null 2>&1; then
    if firewall-cmd --state 2>/dev/null | grep -q "running"; then
      echo "Firewall firewalld... [OK]"
    else
      echo "[WARNING] Firewall firewalld is inactive"
    fi
  else
    echo "[WARNING] No supported firewall command found"
  fi
}

echo "====== SYSTEM MONITOR RESULT ======"
echo
echo "[HEALTH CHECK]"

PID="$(pgrep -f "$APP_PATTERN" | head -n 1 || true)"
if [ -z "$PID" ]; then
  echo "Checking process '${APP_PATTERN}'... [FAIL]"
  exit 1
fi
echo "Checking process '${APP_PATTERN}'... [OK] (PID: ${PID})"

if ss -tuln | grep -q ":${APP_PORT} "; then
  echo "Checking port ${APP_PORT}... [OK]"
else
  echo "Checking port ${APP_PORT}... [FAIL]"
  exit 1
fi

echo
echo "[FIREWALL CHECK]"
check_firewall

CPU_USAGE="$(get_cpu_usage)"
MEM_USAGE="$(get_mem_usage)"
DISK_USED="$(get_disk_usage)"

echo
echo "[RESOURCE MONITORING]"
echo "CPU Usage : ${CPU_USAGE}%"
echo "MEM Usage : ${MEM_USAGE}%"
echo "DISK Used : ${DISK_USED}%"

awk "BEGIN {exit !(${CPU_USAGE} > 20)}" && echo "[WARNING] CPU threshold exceeded (${CPU_USAGE}% > 20%)"
awk "BEGIN {exit !(${MEM_USAGE} > 10)}" && echo "[WARNING] MEM threshold exceeded (${MEM_USAGE}% > 10%)"
awk "BEGIN {exit !(${DISK_USED} > 80)}" && echo "[WARNING] DISK threshold exceeded (${DISK_USED}% > 80%)"

mkdir -p "$LOG_DIR"
rotate_logs

printf '[%s] PID:%s CPU:%s%% MEM:%s%% DISK_USED:%s%%\n' \
  "$(timestamp)" "$PID" "$CPU_USAGE" "$MEM_USAGE" "$DISK_USED" >> "$LOG_FILE"

echo
echo "Log written: ${LOG_FILE}"
