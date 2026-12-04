# 변경 이력 (`CHANGELOG.md`)

AI 에이전트가 사용자의 `MEMORY.md`에 기록된 적용 버전과 이 문서를 비교해 **이후 추가된 팁만** 빠르게 선별·제안할 수 있도록 버전별 변경 사항을 기록합니다.

---

## v1.2 (2026-12-04)

커뮤니티 공유와 첫 화면 이해도를 높이고, 순찰 precheck 스크립트를 문서와 100% 일치시켰습니다.

| 대상 모듈 / 문서 | 핵심 한 줄 요약 |
|---|---|
| `README.md` | **첫 화면 개편 & 범용 10줄 룰 추가:** 상단에 한 줄 가치 제안, 순수 PC 실측 Before/After 요약표, 3층+일회용 작업자 Mermaid 구조도를 배치하고, Orca 없이 Claude Code·Codex·Antigravity·Grok에 바로 붙여 쓰는 **범용 10줄 룰** 섹션 추가. |
| `AI-SETUP.md` | **0단계(`git clone --depth 1`) 추가:** 웹 페이지만 읽어 `modules/*/SKILL.md`·스크립트를 놓치는 문제를 막기 위해 임시 폴더에 전체 클론(또는 zip) 후 적용·삭제하는 0단계 추가 및 버전 마커 예시 `v1.2` 갱신. |
| `modules/worker-patrol/scripts/patrol-precheck.ps1` | **조기 감지 2종 실제 구현:** `SKILL.md`에 명시된 ① `activity`가 `waiting on its background task`로 15분+ 머물며 대상 PR CI가 이미 완료/머지/종료된 경우, ② `worker-read` 비-사용자 출력에 `command not found`가 2회 이상 반복되는 경우를 PowerShell 5.1(ASCII·UTF-8·fail-open)로 구현해 문서와 코드 100% 일치. |

---

## v1.1 (2026-12-04)

AI 자동 세팅 프로토콜과 12월 실측 기반 토큰 최적화 팁을 추가했습니다.

### 신규 문서 · 구조
- **`AI-SETUP.md` (신규):** 링크만 넘기면 AI가 환경 스캔 → 3가지 질문 → 프리셋 3종 선별·치환 설치 → 토큰 누수 진단·청소 → 승인 게이트 → `MEMORY.md` 버전 마커 기록 및 온디맨드 업데이트(방식 A)까지 수행하는 실행 프로토콜 추가.
- **`README.md` 개편:** 최상단에 "AI에게 링크만 주고 세팅하기" 섹션(복붙 프롬프트 2종)과 도입 프리셋 3종(입문 / 프로젝트 / 극한 절약) 표 추가.

### 12월 실측 기반 토큰 최적화 팁 (모듈별 diff 요약)

| 대상 모듈 / 문서 | 핵심 한 줄 요약 |
|---|---|
| `one-shot-workers`, `pr-verify`, `item-lifecycle`, `PLAYBOOK.md` | **세션 내 CI 대기 금지 → 0토큰 이벤트 대기:** 작업자 세션 안에서 `gh pr checks --watch`·폴링 루프를 금지하고, 푸시·PR 열기 직후 종료·보고한 뒤 PM이 `orca automations create --once --on "github.ci_finished subject=<owner/repo>#<PR>"` 로 0토큰 대기하며, 완료·머지된 PR 자동화는 즉시 정리. |
| `worker-patrol`, `PLAYBOOK.md` | **순찰 precheck 조기 감지 강화:** 30~90분 무활동 외에도 `waiting on its background task` 15분+ 상태에서 PR CI가 이미 완료됐거나 출력에 `command not found` 가 2회 이상 반복되는 경우를 조기 감지해 즉시 깨움. |
| `pr-verify`, `PLAYBOOK.md` | **2차 이상 재리뷰 증분(diff만 확인):** 재리뷰 지시문에 직전 리뷰 `검토 커밋 <prev_sha>` 를 넘기고, PR 전체를 다시 읽지 않고 `git diff <prev_sha>..HEAD` 와 직전 지적 반영 여부·직접 영향 호출자/테스트만 집중 검토. |
| `token-diet`, `one-shot-workers`, `PLAYBOOK.md` | **`Read`/`Edit` 네이티브 도구 우선 & 2단계 테스트 & 20KB 로그 제한:** `Bash` 로 `cat`/`sed` 파일 통째 읽기·수정 금지, 수정 중간에는 변경 파일 단위 테스트만 돌리고 전체 `lint`/`tsc`/전체 테스트는 푸시 직전 1회만 실행, 단일 20KB 이상 로그 출력 금지. |
| `token-diet`, `home-daily-reset`, `PLAYBOOK.md` | **시작 컨텍스트 다이어트 & 조기 압축:** `SOUL.md` 공통 블록 슬림화(20~45줄), `MEMORY.md` 10KB대 유지·아카이빙(`memory/<주제>.md` 분리), 긴 주제 탭은 결정·다음 단계 정리 후 새 대화 안내, Claude Code 200K+ 폭증 억제용 조기 압축(`CLAUDE_CODE_AUTO_COMPACT_WINDOW=180000`) 팁 추가. |
| `one-shot-workers`, `PLAYBOOK.md` | **작업자 탭 구분 제목:** `--worktree current` 작업자 탭이 사용자 대화 탭과 섞이지 않도록 `--task-title "🤖 [워커·<담당>] <짧은 제목>"` 필수 지정. |
| `model-fallback`, `PLAYBOOK.md` | **역할별 모델 분리 및 80% 한도 대응:** 코드 리뷰만 고추론 `medium` 유지, 조사·문서·일반 점검은 가벼운/대체 모델로 분산하고, 주력 모델 주간 한도 80% 초과 시 여유 계정 또는 대체 AI(예: Antigravity/Gemini → Grok 순)로 전환. |
| `token-diet`, `PLAYBOOK.md` | **QA 최소 캡처:** 통과 화면 전체 스크린샷 금지, DOM 수치·텍스트 요약 한 줄로 보고하고 실패 근거·레이아웃 이상(잘림·겹침)만 최소 캡처. |

---

## v1.0 (2026-12-01)

- 첫 공개: 운영 원칙 및 실측 근거 문서(`PLAYBOOK.md`), 독립 Orca 스킬 모듈 11종(`modules/`), 봇 SOUL·기억 템플릿(`templates/`), Bot Metrics 플러그인 안내.
