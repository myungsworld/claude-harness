---
description: "Autonomous pipeline: spec → go → check → ship → evolve in one shot. Selects mode automatically — Interactive (vague requirement, user runs /discover+/spec first), Council (complex, 4-voice parallel spec), or Direct (clear requirement, immediate build). Auto-retries check up to 3 times before pausing for user input. Runs /evolve automatically on PR+CI success."
---

# /harness/orbit — 자율 파이프라인 (spec→go→check→ship→evolve)

요구사항 하나로 전체 개발 사이클을 자동 실행합니다.
모드를 자동 선택하고, `/check` 실패 시 최대 3회 재시도하며, PR+CI 성공 후 `/evolve` 를 자동 실행합니다.

**CRITICAL**: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` 를 먼저 실행하세요.

> 정책: 보안 민감 변경(인증/권한/시크릿)은 자동 머지를 지원하지 않습니다.
> PR 생성까지 자동화하며, **머지는 반드시 사람이 승인**합니다.

## Usage

```
/harness/orbit "결제 API 타임아웃 재시도 로직 추가"   # 직접 실행 (Direct 모드)
/harness/orbit                                         # 대화형 모드 자동 선택
/harness/orbit --mode council "인증 아키텍처 리팩토링" # Council 모드 강제
/harness/orbit --dry-run                               # 플랜만 출력, 코드 변경 없음
/harness/orbit --resume                                # 중단된 파이프라인 재개
/harness/orbit status                                  # 현재 실행 상태 확인
```

## 모드 자동 선택

요구사항 명확도와 복잡도를 분석하여 모드를 결정합니다:

| 모드 | 트리거 조건 | 동작 |
|---|---|---|
| **Interactive** | 요구사항이 모호하거나 불완전한 경우 | `/discover` → `/spec` 실행 후 사용자 확인 |
| **Council** | 아키텍처 변경, 복잡한 트레이드오프, R ≥ 5개 | 4-voice 병렬 스펙 검토 후 합의 |
| **Direct** | 명확한 요구사항, 범위 한정적 | 즉시 `/spec` → 전체 파이프라인 |

모드 결정 기준:
```
명확성 점수 = (키워드 명확성 + 범위 한정 여부 + 기술 스택 명시 여부) / 3

점수 < 0.5  → Interactive
R ≥ 5 이거나 "아키텍처", "리팩토링", "마이그레이션" 포함 → Council
그 외        → Direct
```

## Procedure

### Phase 0: Prerequisites

```bash
HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"
```

기존 진행 중 파이프라인 확인:
- `$HARNESS_DIR/specs/SPEC-*.md` (status: in-progress) 존재 시 `--resume` 안내

### Phase 1: Spec

**Interactive 모드**: `/harness/discover` → `/harness/spec`
**Council 모드**: 4개 관점(기능/성능/보안/유지보수성)에서 병렬 스펙 검토 → 합의된 SPEC 생성
**Direct 모드**: `/harness/spec` 즉시 실행

SPEC 저장 위치: `$HARNESS_DIR/specs/SPEC-{timestamp}.md`

R이 3개 이상이면 `/harness/team` 팀 구성 여부를 확인합니다.

### Phase 2: Go

`/harness/go` 실행:
- feat/{goal_slug} 브랜치 생성
- TDD 서브에이전트로 구현
- 모든 AC 통과 확인

### Phase 3: Check (최대 3회 재시도)

```
Check 시도 1/3...
  ❌ FAIL — AC1.3 미구현, 보안 WARN 1건
  → 자동 수정 시도 중...

Check 시도 2/3...
  ⚠️  WARN — 보안 WARN 1건 (AC 전체 통과)
  → 사용자 확인: WARN 상태로 계속 진행하시겠습니까? [y/N]
```

재시도 정책:
- FAIL → 실패 항목 자동 수정 후 재시도
- 3회 모두 FAIL → 파이프라인 중단, 사용자 개입 요청
- WARN → 사용자에게 확인 후 진행 여부 결정

### Phase 4: Ship

`/harness/ship` 실행:
- Eval 게이트 통과
- PR 생성 (기본 GitHub `gh pr create`; 다른 호스트면 해당 PR CLI로 대체 — 예: GitLab `glab mr create`, CodeCommit `aws codecommit create-pull-request`)
- PR 본문에 SPEC + Check 리포트 포함

CI 모니터링:
- CI 실패 시 → 원인 분석 후 자동 수정 시도 (최대 2회)
- 수정 후 재push

### Phase 5: Evolve (PR+CI 성공 시 자동)

PR 머지 + CI 통과가 확인되면:
```bash
/harness/evolve --scope auto   # 이번 사이클 데이터 기반 개선 제안
```

제안만 출력하며 자동 적용하지 않습니다 (정책: 자동 뮤테이션 금지).

## 상태 출력 예시

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
 /harness/orbit — 파이프라인 상태
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
 모드:    Direct
 목표:    api-timeout-handling
 SPEC:    SPEC-20260512T120000Z.md ✅

 Phase 1 (spec)  ✅ 완료   R:4개, AC:11개
 Phase 2 (go)    ✅ 완료   T:4개, AC 통과 11/11
 Phase 3 (check) ⏳ 진행중  시도 2/3
 Phase 4 (ship)  ⬜ 대기
 Phase 5 (evolve)⬜ 대기
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

## 중단 및 재개

파이프라인 상태는 `$HARNESS_DIR/specs/SPEC-{timestamp}.md` 의 `status` 필드로 추적합니다:

| status | 의미 |
|---|---|
| `draft` | spec 작성 중 |
| `approved` | go 시작 전 |
| `in-progress` | go 완료, check 진행 중 |
| `shipped` | ship 완료 |
| `done` | evolve 완료 |

`/harness/orbit --resume` 실행 시 마지막 status 에서 재개합니다.

## 보안 게이트 (항상 적용)

어느 페이즈에서든 다음 항목 감지 시 즉시 중단:
- 하드코딩된 시크릿, API 키
- 실제 PII (카드번호, 주민번호, 전화번호)
- 신뢰할 수 없는 입력의 직접 실행 (eval/exec, 비검증 쉘 호출)
- `--no-verify` 를 통한 pre-commit 우회 시도

## Non-goals

- ❌ PR 자동 머지 (사람 승인 필수)
- ❌ 프로덕션 배포 자동화
- ❌ `main` 브랜치 직접 push
