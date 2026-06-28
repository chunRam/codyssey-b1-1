# 05. 디렉토리 권한 및 ACL

## 1. 요구사항

- `AGENT_HOME=/home/agent-admin/agent-app`
- `upload_files`: `agent-common` 그룹 읽기/쓰기 가능
- `api_keys`: `agent-core` 그룹만 접근 가능
- `/var/log/agent-app`: `agent-core` 그룹만 접근 가능

## 2. 수행 명령

아래 명령어를 Ubuntu 터미널에서 그대로 실행할 수 있다.

```bash
sudo mkdir -p /home/agent-admin/agent-app/upload_files
sudo mkdir -p /home/agent-admin/agent-app/api_keys
sudo mkdir -p /var/log/agent-app

sudo chown -R agent-admin:agent-common /home/agent-admin/agent-app
sudo chown -R agent-admin:agent-core /home/agent-admin/agent-app/api_keys
sudo chown -R agent-admin:agent-core /var/log/agent-app

sudo chmod 750 /home/agent-admin/agent-app
sudo chmod 770 /home/agent-admin/agent-app/upload_files
sudo chmod 770 /home/agent-admin/agent-app/api_keys
sudo chmod 770 /var/log/agent-app

sudo setfacl -m g:agent-common:rwx /home/agent-admin/agent-app/upload_files
sudo setfacl -d -m g:agent-common:rwx /home/agent-admin/agent-app/upload_files
sudo setfacl -m g:agent-core:rwx /home/agent-admin/agent-app/api_keys
sudo setfacl -d -m g:agent-core:rwx /home/agent-admin/agent-app/api_keys
sudo setfacl -m g:agent-core:rwx /var/log/agent-app
sudo setfacl -d -m g:agent-core:rwx /var/log/agent-app
sudo setfacl -m g:agent-common:--x /home/agent-admin
```

검증 명령:

```bash
sudo ls -ld /home/agent-admin
sudo ls -ld /home/agent-admin/agent-app
sudo ls -ld /home/agent-admin/agent-app/upload_files
sudo ls -ld /home/agent-admin/agent-app/api_keys
sudo ls -ld /var/log/agent-app

sudo getfacl /home/agent-admin
sudo getfacl /home/agent-admin/agent-app/upload_files
sudo getfacl /home/agent-admin/agent-app/api_keys
sudo getfacl /var/log/agent-app

sudo su - agent-dev -c 'test -w /home/agent-admin/agent-app/upload_files && echo "agent-dev upload_files write OK"'
sudo su - agent-test -c 'test -w /home/agent-admin/agent-app/upload_files && echo "agent-test upload_files write OK"'
sudo su - agent-dev -c 'test -w /home/agent-admin/agent-app/api_keys && echo "agent-dev api_keys write OK"'
sudo su - agent-test -c 'test -w /home/agent-admin/agent-app/api_keys || echo "agent-test api_keys access DENIED OK"'
```

## 3. 발생한 오류 및 해결

디렉토리 생성 전에 `chown`을 실행하여 `No such file or directory` 오류가 발생하였다. 이후 `mkdir -p`를 먼저 실행하여 해결하였다.

또한 `/home/agent-admin` 상위 디렉토리 통과 권한이 부족해 `agent-dev`, `agent-test`가 하위 경로에 접근하지 못했다. 읽기 권한 없이 통과 권한만 부여하였다.

```bash
sudo setfacl -m g:agent-common:--x /home/agent-admin
```

## 4. 검증 결과

```text
drwxr-x--- 1 agent-admin agent-common 40 /home/agent-admin/agent-app
drwxrwx---+ 1 agent-admin agent-common 0 /home/agent-admin/agent-app/upload_files
drwxrwx---+ 1 agent-admin agent-core 0 /home/agent-admin/agent-app/api_keys
drwxrwx---+ 1 agent-admin agent-core 0 /var/log/agent-app
```

```text
agent-dev upload_files write OK
agent-test upload_files write OK
agent-dev api_keys write OK
agent-test api_keys access DENIED OK
```

## 5. 체크리스트

- [x] `AGENT_HOME` 디렉토리가 존재한다.
- [x] `upload_files` 디렉토리가 존재한다.
- [x] `api_keys` 디렉토리가 존재한다.
- [x] `/var/log/agent-app` 디렉토리가 존재한다.
- [x] `upload_files` 그룹이 `agent-common`이다.
- [x] `api_keys` 그룹이 `agent-core`이다.
- [x] `/var/log/agent-app` 그룹이 `agent-core`이다.
- [x] ACL이 설정되어 있다.
- [x] 실제 사용자 접근 권한을 검증했다.

## 6. 설명 포인트

공유 업로드 영역과 보안 키/로그 영역을 그룹 기준으로 분리하여 협업성과 보안성을 동시에 확보하였다.
