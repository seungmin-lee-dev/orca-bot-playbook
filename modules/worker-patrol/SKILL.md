---
name: worker-patrol
description: 멈춘 작업자를 30분마다 찾아 다시 일하게 하는 순찰 자동화. 할 일이 있을 때만 모델을 부르는 precheck 스크립트 포함. 순찰을 만들거나 순찰로 깨어났을 때 읽는다.
---

# 작업자 순찰 (할 일 있을 때만)

## 왜

Home 안에서 돌던 순찰 91번 중 52번이 할 일 없이 끝났고, 그 대화가 길어져 호출마다 약 30만 토큰이 들었다.

## 만들기

```
orca automations create --bot "<PM>" --name "<프로젝트> 작업자 순찰" \
  --trigger "*/30 * * * *" --runs-in new \
  --precheck "powershell -NoProfile -ExecutionPolicy Bypass -File <봇 폴더>\skills\worker-patrol\scripts\patrol-precheck.ps1 -Bot ""<PM>""" \
  --prompt "<아래 '순찰이 할 일'>"
```

- `--runs-in new`: 매번 새 대화라 Home 에 쌓이지 않는다.
- precheck: 아래 중 하나에 해당할 때만 `exit 0`(실행), 아니면 모델을 부르지 않아 0 토큰. 확인이 실패하면 실행(fail open).
  1. **무활동 멈춤:** 30~90분째 활동(`lastActivity`) 없는 작업자. (90분 상한: 이미 재지시했던 작업자 때문에 밤새 헛도는 것을 막는다)
  2. **조기 감지(배경 작업 고착·명령 오류):** `activity` 가 `waiting on its background task` 로 15분 이상 머물면서 대상 PR CI가 이미 완료(또는 머지·종료)됐거나, 작업자 출력(`worker-read`)에 `command not found` 가 2회 이상 반복되는 경우.

## 순찰이 할 일

1. `orca bot work list` 로 멈춘 작업자를 찾는다.
2. 할 일 댓글에 `순찰 재지시` 기록이 없으면 이어서 하라고 한 번 보내고 `순찰 재지시 <dispatch> <시각> <이유>` 댓글을 남긴다(새 대화라 앞 회차를 기억하지 못한다). CI 대기 중 멈춘 작업자는 세션 안 대기를 끊고 푸시 상태로 즉시 종료·보고하도록 지시한다.
3. 이미 한 번 재지시했거나, 사용량 한도·로그인 문제면 다시 시키지 않고 Home 에 한 번 알린다.

## Windows 함정

- Orca 는 precheck 를 시스템 콘솔 코드페이지(예: CP949)로 돌린다 → 스크립트 첫 줄에서 UTF-8 로 바꾼다(포함됨). 안 하면 한글 JSON 이 깨져 매번 실패한다.
- Windows PowerShell 5.1 은 BOM 없는 UTF-8 한글을 잘못 읽는다 → 스크립트는 ASCII 로만.
- `-ExecutionPolicy Bypass` 를 붙인다.
