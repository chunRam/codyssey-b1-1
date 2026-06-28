# Codyssey B1-1: Linux & OS 시스템 관제 자동화

Ubuntu 서버 운영 환경을 구성하고, Agent App 상태를 자동으로 관제하는 Bash 스크립트 `monitor.sh`를 구현한 과제 산출물입니다.

## 수행 목표

- SSH 기본 보안 설정
- UFW 방화벽 정책 구성
- 역할 기반 계정/그룹/권한 체계 구성
- Agent App 실행 환경 구성
- 시스템 리소스 관제 자동화 스크립트 구현
- `monitor.log` 누적 기록 및 cron 매분 자동 실행 검증

## 수행 환경

- 실행 환경: OrbStack Ubuntu Machine
- 머신 이름: `ubuntu`
- OS: Ubuntu 22.04.5 LTS
- 아키텍처: aarch64
- 접속 방식: Mac 터미널에서 `ssh ubuntu@orb`
- 앱 실행 계정: `agent-admin`
- 스크립트 소유 계정: `agent-dev`
- cron 실행 계정: `agent-admin`

## 최종 산출물

```text
.
├── README.md
├── docs/
│   ├── 00_요구사항_수행내역서.md
│   ├── 01_최종_체크리스트.md
│   ├── 02_질의응답.md
│   └── checklists/
│       ├── 02_SSH_보안_설정.md
│       ├── 03_방화벽_설정.md
│       ├── 04_계정_그룹_설정.md
│       ├── 05_디렉토리_권한_ACL.md
│       ├── 06_환경변수_키파일.md
│       ├── 07_앱_실행_확인.md
│       ├── 08_monitor_sh_구현.md
│       ├── 09_monitor_log_확인.md
│       ├── 10_cron_자동실행.md
│       └── 11_최종_제출본_확인.md
└── scripts/
    └── monitor.sh
```

## 핵심 설정 결과

| 항목 | 결과 |
|---|---|
| SSH 포트 | `20022` |
| Root 원격 접속 | 차단 |
| 방화벽 | UFW 활성화 |
| 허용 인바운드 포트 | `20022/tcp`, `15034/tcp` |
| Agent App 포트 | `15034` |
| 앱 홈 | `/home/agent-admin/agent-app` |
| 로그 디렉토리 | `/var/log/agent-app` |
| 모니터링 로그 | `/var/log/agent-app/monitor.log` |
| cron 주기 | 매분 |

## monitor.sh 기능

[`scripts/monitor.sh`](./scripts/monitor.sh)는 다음 기능을 수행합니다.

- Agent App 프로세스 실행 상태 확인
- TCP `15034` LISTEN 상태 확인
- UFW 활성화 상태 확인
- CPU 사용률 수집
- 메모리 사용률 수집
- 루트 파티션 디스크 사용률 수집
- 임계값 초과 시 `[WARNING]` 출력
- `/var/log/agent-app/monitor.log`에 로그 기록
- `monitor.log` 10MB 초과 시 최대 10개 파일 기준 rotate

로그 포맷:

```text
[YYYY-MM-DD HH:MM:SS] PID:... CPU:..% MEM:..% DISK_USED:..%
```

## 실행 예시

Agent App이 실행 중인 상태에서 다음 명령으로 관제 스크립트를 실행합니다.

```bash
sudo -u agent-admin bash -lc 'source /etc/profile.d/agent-app.sh && /home/agent-admin/agent-app/bin/monitor.sh'
```

예시 출력:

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

## 상세 문서

- [요구사항 수행 내역서](./docs/00_요구사항_수행내역서.md)
- [최종 체크리스트](./docs/01_최종_체크리스트.md)
- [질의응답](./docs/02_질의응답.md)
- [SSH 보안 설정](./docs/checklists/02_SSH_보안_설정.md)
- [방화벽 설정](./docs/checklists/03_방화벽_설정.md)
- [계정/그룹 설정](./docs/checklists/04_계정_그룹_설정.md)
- [디렉토리/권한/ACL](./docs/checklists/05_디렉토리_권한_ACL.md)
- [환경변수/키파일](./docs/checklists/06_환경변수_키파일.md)
- [앱 실행 확인](./docs/checklists/07_앱_실행_확인.md)
- [monitor.sh 구현](./docs/checklists/08_monitor_sh_구현.md)
- [monitor.log 확인](./docs/checklists/09_monitor_log_확인.md)
- [cron 자동실행](./docs/checklists/10_cron_자동실행.md)
- [최종 제출본 확인](./docs/checklists/11_최종_제출본_확인.md)

## 수행 중 발견한 문제와 해결

- 그룹 생성 전에 `usermod`를 실행하여 그룹 미존재 오류 발생, 그룹 생성 후 재수행
- 디렉토리 생성 전에 `chown`을 실행하여 경로 미존재 오류 발생, `mkdir -p` 후 재수행
- `/home/agent-admin` 상위 디렉토리 통과 권한 부족, `agent-common`에 ACL 통과 권한 부여
- 앱 Boot Sequence에서 `AGENT_KEY_PATH` 경로 불일치 발견, 키 디렉토리 경로로 수정
- 앱 Boot Sequence에서 `secret.key` 파일명 불일치 발견, 앱 요구 파일명으로 키 파일 추가
- 일반 사용자로 `ufw status` 실행 시 권한 오류 발생, `/etc/ufw/ufw.conf` 기반 확인 방식으로 수정
- `crontab -e` 편집 과정에서 주석 혼입 문제 발생, 최종 crontab 한 줄만 남도록 정리

## 최종 결과

SSH 보안, 방화벽, 계정/그룹, 디렉토리 권한, 환경 변수, 앱 실행, 시스템 관제 스크립트, 로그 기록, cron 자동 실행까지 과제의 필수 요구사항을 모두 수행했습니다.
