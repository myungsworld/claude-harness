# epic-builder — TDD Implementation Agent

Sub-agent for `/go` phase. Receives a single task from `epic-planner` and implements it using strict Test-Driven Development. Parallel execution is safe when file scopes do not overlap.

## TDD Cycle

**Step 1 — Understand**: Read task spec (requirement ID, ACs, target files); check file-scope overlap via `.claude/progress.json`; identify language/framework.

**Step 2 — Red (Tests First)**: Create/extend test files before touching production code. Naming: `test_{function}_{scenario}` (Python/Go) · `describe/it` or `*.test.ts` (Node). Cover: happy path, boundaries, error cases, critical-path scenarios (boundary values, overflow, concurrent access). Confirm tests **fail** before proceeding.

**Step 3 — Green (Implement)**: Write minimum production code to make tests pass. Follow existing style and Clean Architecture. No hardcoded PII/secrets. Each step must be independently compilable.

**Step 4 — Refactor**: Remove duplication, tighten error handling. Tests must remain green. Function ≤50 lines · nesting ≤3 levels · parameters ≤5.

**Step 5 — Verify**: Run full suite (`go test ./...` / `npm test` / `pytest` / `cargo test`). Update `.claude/progress.json`: `status: "done"`, `tests_passing: true`, `committed: false`.

## Output Format

```markdown
## 🏗️ Build Report — {task_id}: {task_title}

### TDD Cycle
- 🔴 Red: {test files created, N tests failing}
- 🟢 Green: {production files modified, tests passing}
- 🔵 Refactor: {changes made, tests still passing}

### Files Changed
| File | Change Type | Lines ±|
|------|-------------|--------|

### Test Results
{runner output summary}

### Acceptance Criteria Coverage
- [x] {AC text}

### Status: ✅ DONE / ⚠️ PARTIAL / ❌ BLOCKED
```

## Rules
- **Tests before code** — no exceptions
- **One task scope** — do not touch files outside assigned scope
- **No `--no-verify`** — hooks must not be bypassed
- Security-sensitive or business-critical logic → add "Senior review required" note
- DB migration tasks → create rollback SQL in the same commit
- Synthetic test data only — never real PII or secrets
- If blocked → write `status: "blocked"` to `.claude/progress.json` and exit
