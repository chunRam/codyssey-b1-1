# 08. monitor.sh 구현

## 1. 요구사항

- 경로: `/home/agent-admin/agent-app/bin/monitor.sh`
- 소유자: `agent-dev`
- 그룹: `agent-core`
- 권한: `750`
- Bash로 작성
- 프로세스/포트 Health Check
- 방화벽 상태 확인
- CPU/MEM/DISK 수집
- 임계값 경고 출력
- `/var/log/agent-app/monitor.log` 기록
- 10MB/10개 로그 관리

## 2. 수행 명령

저장소를 Ubuntu에서 사용할 수 있는 경우, 아래 명령어로 제출본 스크립트를 운영 위치에 배치할 수 있다.

```bash
sudo mkdir -p /home/agent-admin/agent-app/bin
sudo chown agent-dev:agent-core /home/agent-admin/agent-app/bin
sudo chmod 750 /home/agent-admin/agent-app/bin
sudo cp scripts/monitor.sh /home/agent-admin/agent-app/bin/monitor.sh
sudo chown agent-dev:agent-core /home/agent-admin/agent-app/bin/monitor.sh
sudo chmod 750 /home/agent-admin/agent-app/bin/monitor.sh
sudo bash -n /home/agent-admin/agent-app/bin/monitor.sh
```

앱이 실행 중인 상태에서 검증한다.

```bash
sudo -u agent-admin bash -lc 'source /etc/profile.d/agent-app.sh && /home/agent-admin/agent-app/bin/monitor.sh'
sudo tail -n 5 /var/log/agent-app/monitor.log
```

## 3. 발생한 오류 및 해결

앱이 실행되지 않은 상태에서는 Health Check가 실패하였다.

```text
Checking process 'agent-app-linux-arm64'... [FAIL]
```

이는 요구사항에 맞는 동작이며, 앱 실행 후 재검증하였다.

일반 사용자 `agent-admin`으로 `ufw status`를 실행하면 권한 오류가 발생하였다.

```text
ERROR: You need to be root to run this script
```

해결을 위해 `/etc/ufw/ufw.conf`의 `ENABLED=yes` 값을 확인하는 방식으로 수정하였다.

`sed`로 함수 교체 중 스크립트 크기가 비정상적으로 증가하여 파일 전체를 다시 작성하고 `bash -n`으로 문법 검사를 수행하였다.

## 4. 최종 실행 결과

```text
====== SYSTEM MONITOR RESULT ======

[HEALTH CHECK]
Checking process 'agent-app-linux-arm64'... [OK] (PID: 4052)
Checking port 15034... [OK]

[FIREWALL CHECK]
Firewall UFW... [OK]

[RESOURCE MONITORING]
CPU Usage : 100%
MEM Usage : 5.0%
DISK Used : 8%
[WARNING] CPU threshold exceeded (100% > 20%)

Log written: /var/log/agent-app/monitor.log
```

## 5. monitor.sh 전체 코드

```bash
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
```

## 6. 체크리스트

- [x] `monitor.sh`가 요구 경로에 있다.
- [x] 소유자가 `agent-dev`이다.
- [x] 그룹이 `agent-core`이다.
- [x] 권한이 `750`이다.
- [x] Bash 문법 검사를 통과했다.
- [x] 프로세스 Health Check를 수행한다.
- [x] 포트 Health Check를 수행한다.
- [x] 방화벽 상태를 확인한다.
- [x] CPU/MEM/DISK를 수집한다.
- [x] 임계값 초과 시 경고를 출력한다.
- [x] 로그를 기록한다.
- [x] 로그 용량 관리 로직이 포함되어 있다.

## 7. 설명 포인트

`monitor.sh`는 앱이 정상 실행 중인지 먼저 확인하고, 실패 시 즉시 종료한다. 리소스 임계값은 운영 경고로만 출력하고 스크립트는 계속 진행한다.
