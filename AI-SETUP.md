# AI 자동 세팅 프로토콜 (`AI-SETUP.md`)

이 문서는 사용자가 **플레이북 링크만 AI(Orca 봇)에게 넘겼을 때**, AI가 사용자의 현재 Orca 환경을 진단하고 맞춤형으로 세팅·토큰 최적화·업데이트를 수행하는 실행 절차입니다.

> **핵심 원칙**
> 1. **읽기 먼저, 승인 후 적용:** 환경 스캔과 진단은 즉시 수행하되, `SOUL.md` 수정·자동화 생성/삭제·봇 추가는 반드시 변경 요약을 보여 주고 사용자 승인을 받은 뒤 적용합니다.
> 2. **온디맨드 업데이트 전용(방식 A):** 플레이북 새 팁 확인용 주기적 자동화(주 1회 스케줄 등)는 만들지 않습니다. 사용자가 원할 때만 `MEMORY.md` 버전과 `CHANGELOG.md`를 비교해 새 팁을 반영합니다.

---

## 0단계: 플레이북 전체 확보 (로컬 임시 복제)

웹 페이지(`README.md`나 `AI-SETUP.md`)만 읽으면 `modules/*/SKILL.md` 본문과 `scripts/`·`templates/` 파일을 놓치기 쉽습니다. 작업을 시작하기 전에 먼저 플레이북 저장소 전체를 임시 폴더에 받아 로컬에서 모든 파일을 읽고, 적용이 끝나면 임시 폴더를 삭제합니다.

- **권장 (`git clone --depth 1`):**
  ```sh
  # macOS / Linux
  git clone --depth 1 https://github.com/seungmin-lee-dev/orca-bot-playbook.git /tmp/orca-bot-playbook

  # Windows (PowerShell)
  git clone --depth 1 https://github.com/seungmin-lee-dev/orca-bot-playbook.git "$env:TEMP\orca-bot-playbook"
  ```
- **`git`이 없는 환경:** GitHub 저장소의 `Download ZIP` (`https://github.com/seungmin-lee-dev/orca-bot-playbook/archive/refs/heads/main.zip`)을 임시 폴더에 내려받아 압축을 풉니다.
- **정리:** 5~6단계 적용·기록을 마친 뒤 임시 폴더(`/tmp/orca-bot-playbook` 또는 `$env:TEMP\orca-bot-playbook`)를 삭제합니다.

---

## 1단계: 환경 스캔 (읽기 전용)

사용자에게 질문하기 전에 먼저 아래를 읽어 현재 환경을 파악합니다.

1. **봇 목록 확인:** `orca bot list` 로 봇 이름, 폴더명, 사용 중인 에이전트, 연결된 서비스(GitHub·Slack·Linear 등)를 확인합니다.
2. **기존 봇 파일 점검:** 현재 봇(및 주요 봇) 폴더에서 아래를 확인합니다.
   - `SOUL.md` 줄 수 (45줄 초과 여부, 공통 규칙 중복 여부)
   - `MEMORY.md` 파일 크기 (10KB 초과 여부) 및 `orca-bot-playbook vX.Y 적용` 마커 유무
   - `skills/` 폴더 내 이미 설치된 스킬 목록
3. **자동화 점검:** `orca automations list` 로 폴링(cron) 자동화, `--precheck` 유무, `--runs-in` 설정, 이미 머지·종료된 PR에 남아 있는 자동화를 확인합니다.
4. **OS·셸 확인:** Windows(PowerShell)인지 macOS/Linux(bash/zsh)인지 확인합니다.
5. **측정 플러그인 확인:** `orca plugin list` 로 `Bot Metrics`(`ngoclinh93qt.bot-metrics`) 설치 여부를 확인합니다.

> **분기:** `MEMORY.md`에 이미 `orca-bot-playbook vX.Y 적용` 기록이 있고 사용자가 업데이트를 요청했다면 **2~3단계를 건너뛰고 바로 6단계(업데이트 흐름)**로 갑니다.

---

## 2단계: 사용자에게 딱 3가지만 질문

1단계 스캔 결과를 3~4줄로 요약(봇 수, `MEMORY.md` 크기, 자동화 수, OS)해 보여 준 뒤, 아래 3가지만 묻습니다.

1. **봇 구성 규모:** 봇 1~2개로 간단히 쓰시나요, 아니면 프로젝트별 PM + 전문 업무봇(리뷰·QA·보안 등) 구조로 쓰시나요?
2. **주력 AI와 토큰 한도 여유:** 주로 쓰시는 에이전트(Claude·Codex·Antigravity/Gemini·Grok 등)와 사용량 한도가 여유로운지, 아껴 써야 하는지 알려 주세요.
3. **자동화 수준:** 필요할 때 직접 시키는 수동 중심인가요, 아니면 PR 자동 리뷰·작업자 순찰·매일 Home 새 대화 같은 자동화까지 켤까요?

---

## 3단계: 도입 프리셋 3종 중 선별·치환 설치

사용자 답변에 맞춰 아래 프리셋 중 하나를 추천하고(필요 시 모듈 가감), 각 봇 폴더의 `skills/<모듈 이름>/SKILL.md`에 설치합니다.

| 프리셋 | 추천 대상 | 포함 모듈 |
|---|---|---|
| **입문 팩** | 봇 1~2개, 처음 도입 | `one-shot-workers`, `token-diet`, `owner-escalation` |
| **프로젝트 팩** | 프로젝트별 PM + 업무봇 다중 운영 | 입문 팩 + `pr-verify`, `item-lifecycle`, `home-daily-reset`, `shared-skills-sync` (+ 자동화 희망 시 `worker-patrol`, `weekly-improvement`, `pc-resources`) |
| **극한 절약 팩** | 토큰 한도가 빠듯하거나 비용 최소화 | `token-diet`, `model-fallback`, `one-shot-workers`, `home-daily-reset`, `worker-patrol`(precheck 필수), `pr-verify`(검토 묶음·증분 재리뷰) |

### 환경 치환 규칙
- 스킬 본문의 `<봇 이름>`, `<봇 폴더>`, `<프로젝트>`, `<저장소>`, `<시간대>` 등 자리표시자를 1단계 스캔 결과의 실제 값으로 치환합니다.
- **OS별 스크립트 대응:** 플레이북 기본 스크립트는 Windows PowerShell(`.ps1`)입니다.
  - **Windows (PowerShell):** `powershell -NoProfile -ExecutionPolicy Bypass -File <스크립트 경로>.ps1 ...` 형태로 그대로 연결합니다. (콘솔 UTF-8 출력 설정 및 ASCII 작성 규칙 유지)
  - **macOS / Linux (bash/zsh):** `.ps1`의 로직(조건 충족 시 `exit 0` 실행, 불필요 시 `exit 1` 건너뜀, 조회 오류 시 `exit 0` fail-open)과 동등한 `.sh` 스크립트를 생성해 `chmod +x` 후 `bash <스크립트 경로>.sh`로 `--precheck`에 연결합니다.

---

## 4단계: 기존 봇 토큰 누수 진단·청소

스캔에서 발견된 토큰 누수 원인을 추려 정리 방안을 함께 제안합니다.

1. **긴 `SOUL.md` 슬림화:** 45줄을 넘거나 여러 봇에 중복된 규칙이 있으면 `skills/`로 분리하고, `SOUL.md`에는 정체성·범위·핵심 가드 4~6줄만 남깁니다(목표 20~45줄).
2. **비대한 `MEMORY.md` 아카이빙:** `MEMORY.md`가 **10KB 초과**이면 오래된 상세 내용·완료 이력을 `memory/<주제>.md` 또는 `memory/journal/<YYYY-MM>.md`로 옮기고 `MEMORY.md`에는 날짜+한 줄 색인만 남깁니다. (기존 줄 삭제는 반드시 `orca bot memory forget --fact "<원문>"` 사용)
3. **업무봇 둘러보기(`look-around`) 끄기:** 조율 봇(관리 봇·PM)을 제외한 업무봇은 `orca bot look-around set --bot "<봇>" --off` 로 중복 제안 토큰을 막습니다.
4. **폴링 자동화 → `precheck` 및 이벤트 전환:**
   - 순찰·주기 점검 자동화는 `--runs-in new` + `--precheck`를 붙여 할 일이 없을 때 0토큰으로 건너뛰게 바꿉니다.
   - 개발 작업자 세션 내 `gh pr checks --watch` 대기를 금지하고, `orca automations create --once --on "github.ci_finished subject=<owner/repo>#<PR>"` 0토큰 이벤트 대기로 전환합니다.
   - 이미 머지·종료된 PR에 걸려 있는 자동화는 `orca automations remove <id>` 로 정리합니다.
5. **선택 최적화 안내:**
   - Claude Code에서 긴 세션 컨텍스트 폭증(200K+)이 잦으면 `~/.claude/settings.json`에 `CLAUDE_CODE_AUTO_COMPACT_WINDOW: "180000"` 조기 압축 설정을 안내합니다.
   - `Bot Metrics` 미설치 시 `orca plugin install ngoclinh93qt.bot-metrics` 설치를 안내합니다.

---

## 5단계: 안전 게이트 (승인 후 적용)

실제 변경 전, 아래 항목을 한 표로 요약해 사용자에게 승인을 받습니다.

- 수정할 `SOUL.md` / 아카이빙할 `MEMORY.md` 변경 요약
- 설치·갱신할 스킬 모듈 목록 및 대상 봇
- 생성·수정·삭제할 자동화 목록 (실행 위치 `--runs-in` 및 결과 전달 위치 `--results-to` 명시)
- 새로 만들 봇이 필요하면 직접 만들지 않고 `orca bot create --offer` 제안 카드로 표시

승인받은 항목만 적용하고, 완료 후 적용 결과와 다음 확인 사항을 짧게 보고합니다.

---

## 6단계: 버전 마커 기록 & 이후 업데이트 (방식 A: 온디맨드)

### 최초 적용 완료 시
적용이 끝나면 사용자의 주 봇(또는 관리 봇) `MEMORY.md`에 버전 마커를 한 줄 기록합니다.

```markdown
- YYYY-MM-DD orca-bot-playbook v1.2 적용 (프리셋: <프리셋명>, 모듈: one-shot-workers, token-diet, ...)
```

### 추후 사용자가 "새 팁 확인해 줘"라고 요청할 때
1. `MEMORY.md`에서 마지막 적용 버전(예: `v1.2`)과 설치된 모듈 목록을 읽습니다.
2. 플레이북의 [CHANGELOG.md](CHANGELOG.md)를 읽어 **적용 버전 이후 추가된 항목만** 추립니다.
3. 새 항목이 없으면 `"현재 최신 버전(vX.Y)이 적용되어 있습니다."`라고 한 줄로 답합니다.
4. 새 항목이 있으면 사용자의 현재 봇 구성·OS·설치 모듈에 해당하고 아직 미적용인 팁만 골라 **대상 모듈·핵심 효과·변경 내용**을 요약해 제안합니다.
5. 사용자가 고른 항목만 적용한 뒤, 기존 마커를 `orca bot memory forget --fact "..."` 로 지우고 최신 버전 마커로 갱신합니다.
