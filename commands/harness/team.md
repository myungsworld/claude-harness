---
description: "Agent team manager. Browse org libraries (epic org list/show), hire existing teams (epic team link), or interactively design a new team (3–6 agents, Pipeline/Fan-out/Expert-Pool/Producer-Reviewer/Supervisor pattern). Syncs agents to .claude/agents/ and registers them for /go to use."
---

# /harness/team — 에이전트 팀 설계 및 관리

전담 에이전트 팀을 설계하고 `.claude/agents/`에 동기화합니다.
`/harness/go` 실행 시 자동으로 팀 에이전트를 활용합니다.

**CRITICAL**: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` 를 먼저 실행하세요.

## Usage

```
/harness/team                         # 인터랙티브 팀 설계
/harness/team list                    # 현재 프로젝트의 에이전트 목록
/harness/team show {name}             # 특정 에이전트 상세 보기
/harness/team link {template-name}    # claude-harness 기존 팀 가져오기
/harness/team remove {name}           # 에이전트 삭제
/harness/team sync                    # .claude/agents/ 동기화 재실행
```

## Procedure

### Step 0: Prerequisites

- Harness 디렉토리 확인: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"`
- 현재 프로젝트의 `.claude/agents/` 디렉토리 확인
- SPEC 파일이 있으면 로드하여 팀 설계 컨텍스트로 활용

### Step 1: 팀 설계 모드 선택

```
어떻게 팀을 구성하시겠습니까?

1. 인터랙티브 설계 — 요구사항에 맞춰 새 팀 구성 (권장)
2. 기존 팀 가져오기 — claude-harness 라이브러리에서 선택
3. 목록 보기 — 현재 등록된 에이전트 확인
```

### Step 2: 인터랙티브 팀 설계

SPEC의 Requirements 또는 사용자 설명을 기반으로 적합한 패턴을 추천합니다:

#### 지원 패턴

| 패턴 | 설명 | 적합한 경우 |
|---|---|---|
| **Pipeline** | A → B → C 순차 처리 | 각 단계가 이전 결과에 의존 |
| **Fan-out** | Orchestrator → [A, B, C] 병렬 | 독립적 병렬 작업 |
| **Expert-Pool** | 전문가 풀에서 라우팅 | 다양한 도메인 전문성 필요 |
| **Producer-Reviewer** | 생성 → 검토 반복 | 품질 게이트 중요 |
| **Supervisor** | Supervisor가 하위 에이전트 조율 | 복잡한 다단계 오케스트레이션 |

#### 팀 규모 제약
- 최소 **3개**, 최대 **6개** 에이전트
- 에이전트가 많을수록 오버헤드 증가 → 최소 필요한 수로 구성

#### 설계 질문 (인터랙티브)

```
1. 어떤 작업을 병렬로 처리해야 합니까? (예: 백엔드/프론트엔드 동시 개발)
2. 품질 게이트가 필요합니까? (코드 리뷰, 보안 검토 등)
3. 특정 도메인 전문성이 필요합니까? (결제, 인증, DB 마이그레이션 등)
```

### Step 3: 에이전트 정의 생성

각 에이전트를 `.claude/agents/{name}.md` 형식으로 생성합니다:

```markdown
---
name: {agent-name}
description: {한 줄 설명. /go가 이 에이전트를 언제 호출할지 판단하는 기준}
tools:
  - Read
  - Edit
  - Bash
  - {필요한 도구만}
---

# {Agent Name}

## Role
{이 에이전트의 전문 역할}

## Responsibilities
- {책임 1}
- {책임 2}

## Constraints
- {제약 사항 — 보안 규칙 포함}
- PII/시크릿 하드코딩 금지
- pre-commit 훅 우회 금지

## Output Format
{결과 출력 형식}
```

### Step 4: 팀 구성 확인 및 동기화

생성된 팀 구성을 표로 출력합니다:

```
📋 팀 구성 미리보기 (Fan-out 패턴)

  ┌─────────────────────────────────────────┐
  │           orchestrator                  │
  └────────┬──────────┬──────────┬──────────┘
           │          │          │
     backend-dev  frontend-dev  db-schema
     (R1, R2)     (R3, R4)      (R5)

에이전트 3개 | Fan-out 패턴 | /go 자동 활용: 예
```

확인 후 `.claude/agents/`에 동기화합니다:

```bash
mkdir -p ".claude/agents"
# 각 에이전트 파일 생성
```

### Step 5: 전환

```
✅ 팀 구성 완료
   패턴: {pattern}
   에이전트: {N}개 → .claude/agents/ 동기화 완료

다음 단계:
  - SPEC이 없으면: /harness/spec 으로 요구사항 정의
  - SPEC이 있으면: /harness/go 로 구현 시작 (팀 에이전트 자동 활용)
```

## claude-harness 라이브러리 팀 (`/harness/team link`)

`$HARNESS_DIR/agents/` 에서 사전 정의된 팀을 가져옵니다:

| 팀 이름 | 패턴 | 구성 |
|---|---|---|
| `standard-review` | Producer-Reviewer | developer + code-reviewer + security-reviewer |
| `full-stack` | Fan-out | backend-dev + frontend-dev + db-schema |
| `api-service` | Pipeline | designer + implementer + contract-reviewer |
| `data-migration` | Pipeline | analyzer + migrator + validator |

```
/harness/team link standard-review   # 기존 팀 구성 현재 프로젝트에 적용
```

## 에이전트 설계 원칙

- **단일 책임**: 에이전트 하나는 하나의 역할만
- **최소 도구**: 필요한 도구만 부여 (최소 권한 원칙)
- **명확한 description**: `/harness/go` 가 언제 이 에이전트를 호출할지 판단하는 근거
- **보안 규칙 내재화**: 모든 에이전트에 PII/시크릿 규칙 포함

## Non-goals

- ❌ 에이전트 수 6개 초과 설계
- ❌ 에이전트에 프로덕션 DB 직접 접근 권한 부여
