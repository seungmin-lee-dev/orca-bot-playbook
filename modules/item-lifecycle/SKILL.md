---
name: item-lifecycle
description: Orca 할 일(Item)을 닫고, 기다리게 하고, 작업 폴더를 정리하는 규칙. 머지 직후, 할 일을 Waiting 으로 둘 때, 작업자를 닫을 때 읽는다.
---

# 할 일 끝내기·기다리기·정리

## 머지되면 바로 done · 자동화 정리

- 원래 할 일은 머지 확인 그 자리에서 `orca bot item done <n>`.
- PR 이 머지·종료되면 그 PR 에 걸려 있는 CI 대기 등 일회성·잔존 자동화도 `orca automations list` 로 확인해 `orca automations remove <id>` 로 바로 정리한다.
- 공용 개발 서버 확인이 더 필요하면 별도 '개발 확인' 할 일로 떼서 배포 완료 이벤트에 묶는다. 원래 할 일을 Waiting 으로 붙잡지 않는다.

## Waiting 에는 깨울 장치

- Waiting 으로 둘 때는 그 이벤트에 묶은 `--once` 자동화나 기한(`--by`)을 같이 만들고 `--note` 에 이름을 적는다.
  - 예(PR CI 대기): `orca automations create --bot "<봇>" --name "<PR> CI 대기" --once --on "github.ci_finished subject=<owner/repo>#<PR>" --runs-in chat --results-to chat --prompt "..."` (0토큰 이벤트 대기)
- 선행 할 일을 done 하거나 PR 이 머지될 때마다 그걸 기다리던 Waiting 을 찾아 재개한다.
- 작업자가 일하는 중이면 Waiting 이 아니라 In progress.

(근거: 머지 뒤 확인만 남은 할 일 7개와 선행을 기다리던 할 일 4개가 깨울 연결 없이 며칠 방치됐다)

## 작업 폴더 정리

작업자 닫기 → 아래가 모두 맞으면 `orca worktree rm --worktree <sel> --delete-branch`:
- `git status --porcelain` 비어 있음
- 원격에 안 올린 커밋 없음
- PR 머지 확인

`--force` 는 쓰지 않는다. 하나라도 안 맞으면 지우지 않고 이유를 할 일에 남긴다.
