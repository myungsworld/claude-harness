---
description: "Go phase. Run after /spec. Reads the approved SPEC file, maps Requirements to tasks, executes via TDD subagents (parallel where safe, worktree-isolated when files overlap), integrates results, and verifies all Acceptance Criteria before handing off to /check."
---

# /harness/go — 구현 실행 (TDD 서브에이전트)

승인된 SPEC 파일을 읽어 Requirements를 태스크로 분해하고, TDD 서브에이전트를 통해
구현 후 `/harness/check` 실행을 안내합니다.

**CRITICAL**: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` 를 먼저 실행하세요.

## Usage

```
/harness/go                          # 최신 approved SPEC 자동 로드
/harness/go SPEC-20260512T120000Z    # 특정 SPEC 지정
/harness/go --dry-run                # 태스크 플랜만 출력 (코드 변경 없음)
/harness/go --resume                 # 중단된 구현 재개
```

## Procedure

### Step 0: Prerequisites

- Harness 디렉토리 확인: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"`
- `$HARNESS_DIR/specs/SPEC-*.md` 에서 `status: approved` 또는 `status: draft` 파일 로드
  - approved 없으면 최신 draft를 로드하고 "이 SPEC으로 진행하시겠습니까?" 확인
- SPEC 파일에서 `goal_slug` 추출

### Step 1: feature 브랜치 생성

```bash
GOAL_SLUG=$(grep 'goal_slug:' "$SPEC_FILE" | awk '{print $2}')
BRANCH="feat/${GOAL_SLUG}"
git checkout -b "$BRANCH" 2>/dev/null || git checkout "$BRANCH"
```

브랜치가 이미 존재하면 그대로 사용합니다 (`--resume` 동작).

### Step 2: 태스크 플랜 작성

각 Requirement(R1, R2, …)를 태스크로 매핑합니다:

| 태스크 ID | Requirement | 파일 예측 | 병렬 가능 |
|---|---|---|---|
| T1 | R1. ... | internal/auth/*.go | - |
| T2 | R2. ... | internal/service/*.go | T1과 병렬 |
| T3 | R3. ... | T1 결과물 의존 | T1 완료 후 |

파일 오버랩이 있는 태스크는 **직렬** 실행합니다.
파일 오버랩이 없는 태스크는 **병렬** 실행합니다.

### Step 3: TDD 사이클 실행

각 태스크에 대해 Red→Green→Refactor 순서로 진행합니다:

**Red** (실패 테스트 먼저)
- AC를 테스트 케이스로 변환
- 테스트가 실패함을 확인

**Green** (최소 구현)
- 테스트를 통과하는 최소한의 코드 작성
- 보안 규칙 준수: PII 마스킹, 시크릿 하드코딩 금지

**Refactor** (정리)
- 함수 ≤50줄, 중첩 ≤3단계
- 에러 핸들링 완비
- 기존 코드 스타일 유지

병렬 태스크는 동시에 실행하되, 의존 관계가 있는 태스크는 선행 태스크 완료 후 시작합니다.

### Step 4: AC 검증

모든 태스크 완료 후, SPEC의 AC를 하나씩 대조합니다:

```
AC1.1 ✅ TestLoginSuccess — 통과
AC1.2 ✅ TestLoginWrongPassword — 통과
AC1.3 ⚠️  TestLoginLockout — 미구현
```

미통과 AC가 있으면 해당 태스크로 돌아가 구현합니다.
모든 AC가 통과되면 SPEC `status`를 `in-progress`로 업데이트합니다.

### Step 5: SPEC 상태 업데이트 및 전환

```bash
# SPEC 파일 status 업데이트 (BSD/GNU sed 모두 호환)
_tmp=$(mktemp)
sed 's/^status: .*/status: in-progress/' "$SPEC_FILE" > "$_tmp" && mv "$_tmp" "$SPEC_FILE"
```

완료 메시지:

```
✅ 구현 완료
   브랜치: feat/{goal_slug}
   태스크: {N}개 완료
   AC 통과: {M}/{M}
   SPEC: status → in-progress

다음 단계: /harness/check 를 실행하여 코드 검증을 시작하세요.
```

## 보안 게이트 (자동 적용)

구현 중 다음 항목이 감지되면 즉시 중단하고 수정을 요청합니다:
- 하드코딩된 시크릿, API 키, 비밀번호
- 실제 PII (주민번호, 카드번호, 전화번호, 이름)
- 신뢰할 수 없는 입력의 직접 실행 (eval/exec, 비검증 쉘 호출)

## Non-goals

- ❌ SPEC 없이 자유 구현 — `/harness/spec` 먼저 실행
- ❌ `--no-verify` 로 pre-commit 우회
- ❌ `main` 브랜치에 직접 커밋
- ❌ 테스트 없는 코드 머지
