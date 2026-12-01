---
name: pc-resources
description: 여러 작업자가 한 PC 에서 돌 때 메모리·프로세스를 지키는 규칙(QA 병렬 기준, 작업 후 서버 끄기, 정리 자동화, 재부팅 전 대기). QA 나 개발 작업자를 띄울 때, PC 가 느려질 때 읽는다.
---

# PC 자원 지키기

- **QA 는 RAM 80% 미만이면 병렬, 이상이면 1개씩.** 새 QA 를 띄우기 전에 RAM 을 잰다.
- **작업 후 서버 끄기:** 개발·QA·시안 작업자 지시문 끝에 `보고 전에 본인이 띄운 개발 서버·시험 DB 를 끄고 PID·포트를 보고한다. 다른 작업자 것은 끄지 않는다.` (끝난 뒤에도 시험 서버가 남아 자원을 잡았다)
- **남은 것 정리:** 프로젝트별 정리 자동화(예: 15분마다, precheck 로 대상이 있을 때만)로 끝난 작업의 개발 서버를 정리한다.
- **PC 전체 점검**은 정리 담당 봇 하나에: RAM 70% 넘으면 남은 프로세스·포트 정리, 하루 한 번 오래된 탭 정리.

## 재부팅 전 대기

모든 에이전트가 쉴 때만 알림을 받으려면 `scripts/all-idle-precheck.ps1` 을 precheck 로 쓴다.

```
orca automations create --bot "<관리 봇>" --name "재부팅 가능 알림" \
  --trigger "*/10 * * * *" --runs-in new \
  --precheck "powershell -NoProfile -ExecutionPolicy Bypass -File <경로>\all-idle-precheck.ps1 -SelfFolder ""<관리 봇 폴더>""" \
  --prompt "모든 작업자가 쉬고 있다. 재부팅해도 된다고 알리고 이 자동화를 지운다."
```

알림이 한 번 오면 자동화를 지운다(`orca automations remove <id>`). 일하는 에이전트가 있으면 precheck 가 건너뛰어 토큰을 쓰지 않는다.
