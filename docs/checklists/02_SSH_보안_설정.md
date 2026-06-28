# 02. SSH 보안 설정

## 1. 요구사항

- SSH 접속 포트를 `20022`로 변경한다.
- Root 원격 로그인을 차단한다.
- `sshd`가 `20022` 포트에서 LISTEN 중인지 확인한다.

## 2. 수행 명령

아래 명령어를 Ubuntu 터미널에서 그대로 실행할 수 있다.

```bash
sudo install -d -m 755 /etc/ssh/sshd_config.d
sudo tee /etc/ssh/sshd_config.d/99-agent-security.conf > /dev/null <<'EOF'
Port 20022
PermitRootLogin no
EOF
sudo chmod 644 /etc/ssh/sshd_config.d/99-agent-security.conf
sudo sshd -t
sudo service ssh restart
```

설정 확인 명령:

```bash
sudo sshd -T | grep -E '^(port|permitrootlogin) '
ss -tulnp | grep sshd
```

## 3. 검증 결과

```bash
gimtaeu@ubuntu:~$ sudo sshd -T | grep -E '^(port|permitrootlogin) '
port 20022
permitrootlogin no
```

```bash
gimtaeu@ubuntu:~$ ss -tulnp | grep sshd
tcp LISTEN 0 128 0.0.0.0:20022 0.0.0.0:* users:(("sshd",pid=3397,fd=3))
tcp LISTEN 0 128 [::]:20022 [::]:* users:(("sshd",pid=3397,fd=4))
```

## 4. 체크리스트

- [x] SSH 포트가 `20022`로 변경되어 있다.
- [x] Root 원격 접속이 차단되어 있다.
- [x] 설정 문법 검사를 통과했다.
- [x] SSH 서비스가 재시작되었다.
- [x] `sshd`가 `20022` 포트에서 LISTEN 중이다.

## 5. 설명 포인트

기본 SSH 포트인 `22` 대신 `20022`를 사용하고, root 원격 접속을 차단하여 기본적인 서버 접근 보안을 강화하였다.
