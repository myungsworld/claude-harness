---
description: "Check phase. Run after /go. Launches parallel agents (reviewer + auditor + test runner) and adds scope-based checks (API contract, accessibility, migration safety, infra config) based on changed file types. Outputs PASS/WARN/FAIL per dimension with spec coverage verification."
---

# /harness/check — 병렬 코드 검증 (Reviewer + Auditor + Test Runner)

`/harness/go` 완료 후 실행합니다. reviewer, auditor, test runner를 병렬 에이전트로 실행하고
변경 파일 타입에 따라 스코프 기반 체크를 추가합니다.

**CRITICAL**: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` 를 먼저 실행하세요.

## Usage

```
/harness/check                        # 현재 브랜치 전체 변경사항 검증
/harness/check --spec SPEC-*.md       # 특정 SPEC 기준으로 AC 검증
/harness/check --quick                # 테스트 러너 생략, 정적 분석만
/harness/check --fix                  # WARN 이하 자동 수정 시도
```

## Procedure

### Step 0: Prerequisites

- Harness 디렉토리 확인: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"`
- 변경 파일 수집: `git diff origin/main...HEAD --name-only`
- 연결된 SPEC 파일 로드 (`status: in-progress` 기준)

### Step 1: 병렬 에이전트 실행

세 에이전트를 **동시에** 실행합니다:

| 에이전트 | 역할 | 참조 커맨드 |
|---|---|---|
| `code-reviewer` | 코드 품질, 스타일, 복잡도 | `/harness/review` |
| `security-reviewer` | PII/시크릿, SQL 인젝션, 인증 | `/harness/review --security` |
| `test-advisor` | 테스트 커버리지, 누락 케이스 | `/harness/test` |

각 에이전트는 독립적으로 실행되며 결과를 취합합니다.

### Step 2: 스코프 기반 체크 (자동 감지)

변경 파일 확장자/경로를 분석하여 필요한 추가 체크를 자동 활성화합니다:

| 감지 패턴 | 추가 체크 |
|---|---|
| `*.proto`, `*openapi*.yaml`, `*swagger*` | API 계약 — breaking change 탐지 (`api-contract`) |
| `migrations/`, `*.sql`, `*_migration.go` | DB 마이그레이션 안전성 — lock/destructive op (`db-migrate`) |
| `*.html`, `*.tsx`, `*.vue` (UI 파일) | 접근성 — WCAG 2.1 AA 기본 항목 |
| `terraform/`, `*.tf`, `k8s/`, `*.yaml` (인프라) | 인프라 설정 — region, 시크릿 노출 여부 |
| `*auth*`, `*payment*`, `*billing*` | 인증/결제 등 민감 플로우 — 추가 보안 검토 필수 표시 |

### Step 3: AC 검증

SPEC 파일의 모든 AC를 하나씩 대조합니다:

```
📋 AC 검증 (SPEC: api-timeout-handling)
  AC1.1 ✅ TestLoginSuccess — 통과
  AC1.2 ✅ TestLoginWrongPassword — 통과
  AC1.3 ❌ TestLoginLockout — 테스트 없음
  AC2.1 ✅ TestRequestTimeout — 통과
```

미통과 AC는 FAIL 사유로 기록됩니다.

### Step 4: 결과 취합 및 출력

각 차원별로 PASS / WARN / FAIL 판정을 출력합니다:

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
 /harness/check — 결과 요약
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
 코드 품질        ✅ PASS   함수 최대 42줄, 중첩 최대 2단계
 보안             ⚠️  WARN   PII 로그 마스킹 누락 1건 (handler.go:87)
 테스트 커버리지  ✅ PASS   변경 로직 커버 92%
 API 계약         ✅ PASS   breaking change 없음
 DB 마이그레이션  ✅ PASS   lock-safe, destructive op 없음
 AC 검증          ❌ FAIL   AC1.3 미구현 (TestLoginLockout)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
 최종 판정: ❌ FAIL
 수정 필요: 2건 (FAIL 1, WARN 1)
```

판정 기준:
- **PASS**: 모든 차원 PASS 또는 WARN 이하
- **WARN**: FAIL 없음, WARN 1개 이상
- **FAIL**: FAIL 1개 이상 (AC 미통과 포함)

### Step 5: 전환

**PASS / WARN인 경우**:
```
✅ 검증 통과. /harness/ship 을 실행하여 PR을 생성하세요.
```

**FAIL인 경우**:
```
❌ 검증 실패. 위 항목을 수정 후 /harness/check 를 다시 실행하세요.
   (자동 수정 시도: /harness/check --fix)
```

## 재시도 정책

- `/harness/orbit` 에서 호출될 경우 최대 **3회** 자동 재시도
- 3회 후에도 FAIL이면 사용자 개입 요청 후 중단
- 매 시도마다 FAIL 항목의 diff를 출력하여 진행 상황 가시화

## 판정 등급

| 등급 | 의미 | 후속 조치 |
|---|---|---|
| ✅ PASS | 모든 체크 통과 | `/harness/ship` 진행 |
| ⚠️ WARN | 권고 사항 있음 | 사용자 확인 후 `/harness/ship` 가능 |
| ❌ FAIL | 필수 수정 필요 | 수정 후 `/harness/check` 재실행 |

## Non-goals

- ❌ 프로덕션 DB 직접 실행
- ❌ pre-commit 훅 우회
