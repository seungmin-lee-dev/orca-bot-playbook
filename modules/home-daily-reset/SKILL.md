---
name: home-daily-reset
description: 봇 Home 대화를 매일 한 번 인계 후 새 대화로 바꾸는 자동화. 긴 대화가 호출마다 다시 읽히는 토큰을 줄인다. 자동화를 만들 때와 그 자동화로 깨어났을 때 읽는다.
---

# Home 매일 새 대화

## 왜

PM Home 한 대화가 45시간 이어져 호출마다 약 30만 토큰을 다시 읽었다.

## 만들기

```
orca automations create --bot "<봇>" --name "<봇> Home 새 대화" \
  --trigger "FREQ=DAILY;BYHOUR=5;BYMINUTE=0" --timezone "<지역>" --runs-in chat \
  --prompt "<아래 순서>"
```

## 순서 (자동화 지시문)

1. 진행 중·대기·Needs you 할 일마다 "다음 단계 또는 기다리는 것" 한 줄 댓글. 선행이 이미 끝났는데 대기 중인 할 일은 재개.
2. 채팅으로만 받은 오너 지시를 할 일·MEMORY 로 옮긴다.
3. 지금 대화에 묶인 자동화를 `orca automations edit <id> --runs-in chat` 으로 바꾼다(옛 대화가 닫히면 갈 곳을 잃는다).
4. 아직 일하는 작업자가 있으면 25분 뒤 '결과 수거' 일회성 자동화를 예약한다(옛 Home 에서 띄운 작업자 보고는 새 Home 을 깨우지 않는다).
5. `orca bot new-chat`. 1~4 중 하나라도 실패하면 새 대화를 열지 않고 이유만 남긴다.

## 참고

- 이 자동화 실행 기록은 `dispatch_failed` 로 남을 수 있다. new-chat 이 턴을 끝내기 때문이고 실제로는 된다.
- 새 대화 뒤에도 바쁜 봇은 한두 시간 안에 다시 커진다. Home 을 깨우는 횟수를 줄이는 것(pr-verify 의 검토 묶음, worker-patrol)과 같이 써야 효과가 크다.
