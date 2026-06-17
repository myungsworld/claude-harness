---
description: "Spec phase. Run after /discover (or when the problem is already clear). Converts user requirements into a numbered Requirements + Acceptance Criteria document saved as SPEC-{timestamp}.md. Prompts /team suggestion when 3+ requirements are detected."
---

# /harness/spec — Requirements & Acceptance Criteria 명세 작성

사용자 요구사항을 번호 매긴 **Requirements + Acceptance Criteria** 문서로 변환하고
`$HARNESS_DIR/specs/SPEC-{timestamp}.md`에 저장합니다.

**CRITICAL**: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` 를 먼저 실행하세요.
`.harness/` 같은 프로젝트 내 경로는 절대 사용하지 않습니다.

## Usage

```
/harness/spec                         # 대화에서 요구사항 수집 → SPEC 저장
/harness/spec "결제 API 타임아웃 처리"   # 인라인 목표로 즉시 시작
/harness/spec --from PROBLEM-*.md     # 기존 문제 정의 파일 기반으로 시작
/harness/spec --list                  # $HARNESS_DIR/specs/ 의 SPEC 파일 목록 출력
```

## Procedure

### Step 0: Prerequisites

- Harness 디렉토리 확인: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"`
- `$HARNESS_DIR/specs/PROBLEM-*.md` 최신 파일 확인 (있으면 자동 로드)
- `--from` 플래그가 있으면 해당 PROBLEM 파일을 읽어 context 로 사용

### Step 1: 요구사항 수집

사용자가 제시한 요구사항을 수집합니다. 명확하지 않은 요구사항은 **1~2개**의 명확화 질문으로
좁히되, 질문이 길어지면 `/discover` 로 먼저 문제를 정의하도록 안내합니다.

수집 시 다음을 구분하세요:

| 유형 | 예 |
|---|---|
| 기능 요구사항 | "사용자는 ~할 수 있어야 한다" |
| 비기능 요구사항 | "응답 시간 ≤ 200ms", "가용성 99.9%" |
| 제약 조건 | "기존 API 스키마 유지", "Go 1.22+" |
| 보안 요구사항 | "PII 마스킹", "JWT 만료 24h" |

### Step 2: 번호 매기기 및 구조화

각 요구사항을 `R{n}` 형식으로 번호를 매기고, 각 R에 대해 검증 가능한 AC(수락 기준)를
`AC{n}.{m}` 형식으로 정의합니다.

예:
```
R1. 사용자는 이메일+비밀번호로 로그인할 수 있다.
  AC1.1 유효한 자격증명 → 200 OK + JWT 반환
  AC1.2 잘못된 비밀번호 → 401 Unauthorized
  AC1.3 5회 실패 → 계정 잠금 (30분)
```

### Step 3: /team 제안 (3개 이상 요구사항)

**R이 3개 이상** 감지되면 다음 메시지를 출력합니다:

```
⚠️  요구사항이 {N}개입니다. 병렬 실행을 위해 /harness/team 으로 전담 에이전트 팀을 먼저
    구성하는 것을 권장합니다. 계속 진행하려면 확인해 주세요.
```

사용자가 계속하겠다고 하면 바로 Step 4로 진행합니다.

### Step 4: SPEC 파일 저장

```bash
mkdir -p "$HARNESS_DIR/specs"
TIMESTAMP=$(date -u +%Y%m%dT%H%M%SZ)
SPEC_FILE="$HARNESS_DIR/specs/SPEC-${TIMESTAMP}.md"
```

파일 형식:

```markdown
---
status: draft
created: {ISO-8601 timestamp}
goal_slug: {kebab-case 목표 요약, 예: api-timeout-handling}
source: {PROBLEM 파일 경로 또는 "inline"}
---

# SPEC: {목표 제목}

## Goal
{한 문장 목표}

## Requirements

### R1. {요구사항 제목}
{설명}

**Acceptance Criteria**
- AC1.1: {검증 가능한 조건}
- AC1.2: ...

### R2. ...

## Out of Scope
- {명시적으로 제외하는 항목}

## Constraints
- {스택, 버전, 호환성 제약}

## Notes
- {결정 배경, 트레이드오프, 참고 링크}
```

### Step 5: 전환

저장 후 다음을 출력합니다:

```
✅ SPEC 저장 완료: $HARNESS_DIR/specs/SPEC-{timestamp}.md
   status: draft | requirements: {N}개 | AC: {M}개

다음 단계: /harness/go 를 실행하여 구현을 시작하세요.
팀 구성이 필요하면: /harness/team
```

## Output

`$HARNESS_DIR/specs/SPEC-{timestamp}.md` (status: `draft`)

## 파일 상태 전이

```
draft  →  approved  →  in-progress  →  done
         (/harness/go)    (/harness/go)       (/harness/check PASS)
```

`/harness/go` 실행 시 해당 SPEC의 `status`를 `approved`로 변경합니다.

## Red Flags

- AC가 "~해야 한다" 수준의 검증 불가 항목인 경우 → 정량적 조건으로 재작성 요청
- R이 10개를 초과하는 경우 → 스코프 분할 검토 권고
- 보안/PII 관련 요구사항 누락 시 → 자동으로 보안 항목 추가 제안
- SPEC 없이 `/harness/go` 실행 시 → 이 커맨드 실행 먼저 안내
