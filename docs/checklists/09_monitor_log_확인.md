# 09. monitor.log 누적 기록 확인

## 1. 요구사항

- 로그 파일: `/var/log/agent-app/monitor.log`
- 로그 포맷: `[YYYY-MM-DD HH:MM:SS] PID:... CPU:..% MEM:..% DISK_USED:..%`
- 실행할 때마다 로그가 누적되어야 한다.

## 2. 수행 명령

아래 명령어를 Ubuntu 터미널에서 그대로 실행할 수 있다.

```bash
sudo -u agent-admin bash -lc 'source /etc/profile.d/agent-app.sh && /home/agent-admin/agent-app/bin/monitor.sh'
sudo tail -n 5 /var/log/agent-app/monitor.log
sudo wc -l /var/log/agent-app/monitor.log
```

## 3. 검증 결과

```text
[2026-06-28 18:31:02] PID:4052 CPU:1.6% MEM:6.9% DISK_USED:8%
[2026-06-28 18:33:51] PID:4052 CPU:100% MEM:5.0% DISK_USED:8%
```

```text
2 /var/log/agent-app/monitor.log
```

## 4. 체크리스트

- [x] 로그 파일 경로가 `/var/log/agent-app/monitor.log`이다.
- [x] `monitor.sh` 실행 시 로그가 기록된다.
- [x] 로그가 누적된다.
- [x] 로그 포맷이 요구사항과 일치한다.
- [x] 최근 로그와 라인 수를 확인했다.

## 5. 설명 포인트

로그는 장애 분석과 운영 추적을 위한 핵심 증거이다. 각 실행 시각, PID, CPU, 메모리, 디스크 사용률을 한 줄로 남기도록 구성하였다.
