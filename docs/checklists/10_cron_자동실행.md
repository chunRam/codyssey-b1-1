# 10. cron 자동 실행

## 1. 요구사항

- `agent-admin` 계정 crontab에 `monitor.sh`를 매분 실행하도록 등록한다.
- 1분 후 `monitor.log` 라인 수가 증가해야 한다.

## 2. 수행 명령

아래 명령어는 `crontab -e` 편집기를 열지 않고 cron을 등록한다.

```bash
sudo service cron start
(
  sudo crontab -u agent-admin -l 2>/dev/null | grep -v '/home/agent-admin/agent-app/bin/monitor.sh'
  echo '* * * * * . /etc/profile.d/agent-app.sh; /home/agent-admin/agent-app/bin/monitor.sh >> /var/log/agent-app/monitor_cron.out 2>&1'
) | sudo crontab -u agent-admin -
```

최종 등록 내용은 다음과 같다.

```cron
* * * * * . /etc/profile.d/agent-app.sh; /home/agent-admin/agent-app/bin/monitor.sh >> /var/log/agent-app/monitor_cron.out 2>&1
```

등록 확인:

```bash
sudo crontab -u agent-admin -l
sudo wc -l /var/log/agent-app/monitor.log
sleep 70
sudo wc -l /var/log/agent-app/monitor.log
sudo tail -n 5 /var/log/agent-app/monitor.log
sudo tail -n 20 /var/log/agent-app/monitor_cron.out
```

## 3. 발생한 오류 및 해결

처음에는 `crontab -e` 편집기 선택 및 조작이 어려워 정상 등록되지 않았다. 이후 `nano`를 설치하고 editor로 선택하여 등록하였다.

중간에 cron 주석이 같은 줄에 붙는 문제가 있었으나, 다시 편집하여 최종적으로 cron 한 줄만 남도록 정리하였다.

## 4. 검증 결과

```text
* * * * * . /etc/profile.d/agent-app.sh; /home/agent-admin/agent-app/bin/monitor.sh >> /var/log/agent-app/monitor_cron.out 2>&1
```

자동 실행 전 로그 라인 수:

```text
2 /var/log/agent-app/monitor.log
```

1분 후 로그 라인 수:

```text
3 /var/log/agent-app/monitor.log
```

cron 실행 출력:

```text
[HEALTH CHECK]
Checking process 'agent-app-linux-arm64'... [OK] (PID: 4165)
Checking port 15034... [OK]

[FIREWALL CHECK]
Firewall UFW... [OK]

Log written: /var/log/agent-app/monitor.log
```

## 5. 체크리스트

- [x] `agent-admin` 계정 crontab에 등록했다.
- [x] `monitor.sh`가 매분 실행되도록 설정했다.
- [x] crontab 등록 내용을 확인했다.
- [x] 1분 후 `monitor.log` 라인 수 증가를 확인했다.
- [x] cron 실행 출력 파일을 확인했다.

## 6. 설명 포인트

cron을 사용해 관제 스크립트를 주기 실행하면 사람이 직접 확인하지 않아도 서버 상태가 로그로 계속 누적된다.
