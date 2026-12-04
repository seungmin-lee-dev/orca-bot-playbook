# Orca 봇 운영 플레이북

여러 Orca 봇을 한 팀처럼 굴리면서 **빠르게, 토큰은 적게, 사람은 꼭 필요한 결정만** 하도록 다듬어 온 운영 방식입니다.

- 왜 이렇게 하는지(겪은 문제와 실측 숫자)는 [PLAYBOOK.md](PLAYBOOK.md), 버전별 새 팁은 [CHANGELOG.md](CHANGELOG.md)에 있습니다.
- 환경: 2026-11~12 Orca 데스크톱(Windows·macOS·Linux), Claude Code·Codex·Antigravity(Gemini)·Grok 에이전트. 기본 스크립트는 PowerShell(`.ps1`)이며, macOS/Linux에서는 [AI-SETUP.md](AI-SETUP.md) 안내에 따라 동등한 `.sh`로 치환해 씁니다.

## AI에게 링크만 주고 세팅하기

직접 문서를 다 읽지 않아도, 아래 프롬프트를 복사해 내 Orca 봇에게 보내면 [AI-SETUP.md](AI-SETUP.md) 절차에 따라 **현재 환경 스캔 → 3가지 질문 → 맞춤 프리셋 설치·토큰 누수 정리 → 승인 후 적용**까지 진행합니다.

- **처음 세팅할 때:**
  ```text
  https://github.com/seungmin-lee-dev/orca-bot-playbook 의 AI-SETUP.md 를 읽고 내 Orca 봇 환경을 스캔한 뒤, 나에게 맞는 프리셋과 토큰 최적화 세팅을 제안·적용해 줘.
  ```
- **나중에 새 팁만 업데이트할 때:**
  ```text
  https://github.com/seungmin-lee-dev/orca-bot-playbook 의 CHANGELOG.md 를 확인해서 내 MEMORY.md 에 적힌 버전 이후로 추가된 새 팁만 골라 제안해 줘.
  ```

## 도입 프리셋 3종

봇 스타일은 사람마다 다르니 통째로 가져가지 말고, 내 상황에 맞는 프리셋이나 모듈만 골라 쓰세요. 각 모듈은 혼자서도 동작하는 Orca 스킬입니다.

| 프리셋 | 추천 대상 | 포함 모듈 |
|---|---|---|
| **입문 팩** | 봇 1~2개, 가볍게 시작 | `one-shot-workers` · `token-diet` · `owner-escalation` |
| **프로젝트 팩** | 프로젝트별 PM + 전문 업무봇 다중 운영 | 입문 팩 + `pr-verify` · `item-lifecycle` · `home-daily-reset` · `shared-skills-sync` (+ 자동화 희망 시 `worker-patrol` · `weekly-improvement` · `pc-resources`) |
| **극한 절약 팩** | 토큰 한도가 빠듯하거나 비용 최소화 | `token-diet` · `model-fallback` · `one-shot-workers` · `home-daily-reset` · `worker-patrol`(precheck) · `pr-verify`(검토 묶음·증분 재리뷰) |

## 모듈 고르기

| 이런 문제가 있으면 | 모듈 | 함께 쓰면 좋은 것 |
|---|---|---|
| 봇 대화가 계속 쌓이고 무거워진다 | [one-shot-workers](modules/one-shot-workers/SKILL.md) 일은 일회용 작업자로 | — |
| 봇이 사소한 것까지 물어본다 / 질문 없는 알림이 쌓인다 | [owner-escalation](modules/owner-escalation/SKILL.md) 사람에게 올리는 기준 | — |
| PR 리뷰가 반복되고 검증 순서가 매번 다르다 | [pr-verify](modules/pr-verify/SKILL.md) 크기·위험별 검증 | one-shot-workers |
| 작업자가 멈춰 있는 걸 늦게 안다 | [worker-patrol](modules/worker-patrol/SKILL.md) 할 일 있을 때만 도는 순찰 (+스크립트) | one-shot-workers |
| Home 대화 하나가 너무 길다 | [home-daily-reset](modules/home-daily-reset/SKILL.md) 매일 인계 후 새 대화 | item-lifecycle |
| 할 일이 끝났는데 안 닫히거나, 대기 중인 채 잊힌다 | [item-lifecycle](modules/item-lifecycle/SKILL.md) 닫기·기다리기·정리 | — |
| 토큰이 빨리 닳는다 | [token-diet](modules/token-diet/SKILL.md) 출력·캡처·시안·둘러보기 줄이기 | — |
| 봇이 많아 규칙 맞추기가 힘들다 | [shared-skills-sync](modules/shared-skills-sync/SKILL.md) 원본 한 곳 + 복사 (+스크립트) | templates |
| 개선을 감으로 하고 있다 | [weekly-improvement](modules/weekly-improvement/SKILL.md) 매주 근거로 다듬기 | shared-skills-sync |
| 사용량 한도에 자주 걸린다 | [model-fallback](modules/model-fallback/SKILL.md) 역할별 모델과 대체 | shared-skills-sync |
| PC 가 느려지고 시험 서버가 남는다 | [pc-resources](modules/pc-resources/SKILL.md) 메모리·프로세스 지키기 (+스크립트) | — |

처음이라면 **one-shot-workers → token-diet → owner-escalation** 세 개부터 권합니다. 봇 하나만 써도 효과가 있습니다.

## 넣는 법

1. 원하는 모듈 폴더를 봇 폴더의 `skills/` 아래에 복사합니다.
   ```
   ~/.orca/bots/<봇 폴더>/skills/<모듈 이름>/SKILL.md
   ```
   봇 폴더 이름은 `orca bot list` 로 확인합니다. 다음 대화부터 Orca 가 그 봇의 모든 에이전트에 스킬을 연결합니다.
2. `<…>` 로 된 자리(봇 이름, 저장소, 시간대 등)를 내 환경에 맞게 채웁니다.
3. 내 방식과 다른 규칙은 지우거나 고칩니다. 규칙마다 이유가 적혀 있으니, 그 이유가 나에게 해당하지 않으면 빼도 됩니다.
4. 봇이 여러 개면 shared-skills-sync 의 스크립트로 한 번에 나눠 줍니다.

## 틀

봇을 새로 만들 때 SOUL 출발점으로 씁니다.

| 파일 | 용도 |
|---|---|
| [templates/SOUL-manager.md](templates/SOUL-manager.md) | 여러 봇을 모아 보고받는 관리 봇 |
| [templates/SOUL-pm.md](templates/SOUL-pm.md) | 프로젝트 하나를 맡는 PM 봇 |
| [templates/SOUL-specialist.md](templates/SOUL-specialist.md) | QA·리뷰·보안 같은 업무봇 (작업자가 빌려 쓰는 역할 정의) |
| [templates/memory-topic.md](templates/memory-topic.md) | 기억 주제 파일 (Why·How to apply) |

## 함께 쓰면 좋은 플러그인

- **[Bot Metrics](https://github.com/ngoclinh93qt/orca-bot-metrics)** (`ngoclinh93qt.bot-metrics`, 커뮤니티 플러그인): 봇별 토큰 사용처(시작 문맥, 도구 출력, 다시 읽기, 할 일 없이 끝난 실행)를 이 PC의 Claude Code·Codex 기록에서 집계합니다(외부 전송 없음, Antigravity·Grok은 미집계). `token-diet`와 `weekly-improvement`의 근거 측정에 씁니다.
  ```sh
  orca plugin install ngoclinh93qt.bot-metrics
  ```
  (코드가 실행되는 플러그인이라 처음 실행 시 권한 확인이 한 번 뜹니다. Orca 앱의 **Settings → Plugins**에서도 바로 설치할 수 있습니다.)

## 전체 구성을 따라 해 보고 싶다면

관리 봇 1개 → 프로젝트마다 PM → 전문 분야마다 업무봇 구조로 쓰는 법은 [PLAYBOOK.md 11장](PLAYBOOK.md#11-처음-시작하는-순서)에 순서대로 있습니다.

## 라이선스

MIT. 출처만 남기면 자유롭게 고쳐 쓸 수 있습니다.
