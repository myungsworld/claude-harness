---
description: "Autonomous pipeline: spec → go → check → ship → evolve in one shot. Selects mode automatically — Interactive (vague requirement, user runs /discover+/spec first), Council (complex, 4-voice parallel spec), or Direct (clear requirement, immediate build). Auto-retries check up to 3 times before pausing for user input. Runs /evolve automatically on PR+CI success."
---

# /harness/flow — Complete Flow

Full autonomous pipeline: spec → go → check → ship → evolve in one shot.

## Step 0: Preflight

```bash
HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"
BASE_BRANCH="${BASE_BRANCH:-main}"
mkdir -p $HARNESS_DIR/flow
```

Create `$HARNESS_DIR/flow/PIPELINE-{timestamp}.json`:
```json
{
  "id": "{timestamp}",
  "mode": null,
  "phase": "mode_select",
  "status": "running",
  "spec_file": null,
  "goal_slug": null,
  "branch": null,
  "check_fail_count": 0,
  "max_retries": 3,
  "check_report": null,
  "started_at": "{ISO-8601}",
  "updated_at": "{ISO-8601}",
  "phase_history": []
}
```

Update after every phase transition — this is the checkpoint if context is compacted.

---

## Step 1: Mode Selection

> **Flow Mode — how clear and complex is the requirement?**
>
> **1. Interactive** — Ambiguous or vague. You run `/discover` → `/spec`, then say "flow go".
> **2. Council** — Clear but complex (architecture, trade-offs, multiple concerns). 4-voice council auto-generates spec and proceeds.
> **3. Direct** — Clear and simple. Spec written immediately, build starts now.

**Exception — skip mode selection if code-analysis results are already in context** (output from a static-analysis tool, or Claude's own smell/refactoring analysis of shared code): enter Direct automatically.

Do NOT proceed until the user picks a mode. Record: `"mode": "interactive" | "council" | "direct"`.

---

## Step 2A: Interactive Mode

Tell the user:
> "Run `/discover` to frame the problem, then `/spec` to define what to build. Say **flow go** when the spec is saved with `status: approved`."

**STOP and wait.** On resume:
1. `ls -t $HARNESS_DIR/specs/SPEC-*.md | head -1` — find latest spec
2. Verify `status: approved` in frontmatter. If not, tell user to finish `/spec` first.
3. Extract `goal_slug` → proceed to **Step 3**.

---

## Step 2B: Council Mode

**2B-1** — If the user hasn't described what to build, ask now.

**2B-2** — Launch 4 subagents in parallel (`run_in_background: true`). Each receives ONLY the user's request + relevant codebase context. No cross-contamination.

| Voice | Focus |
|-------|-------|
| **Architect** | Maintainability, extensibility, architectural fit |
| **Skeptic** | Simpler alternatives, hidden costs, YAGNI |
| **Pragmatist** | Timeline, user impact, MVP scope |
| **Critic** | Edge cases, failure modes, migration risks, security |

**2B-3** — After all 4 report back, synthesize: list agreement (→ spec) and disagreement (→ trade-offs). Present to user.

**2B-4** — Write spec at `$HARNESS_DIR/specs/SPEC-{timestamp}.md` with `status: approved`:

```yaml
---
status: approved
created: {ISO-8601}
goal_slug: {kebab-case}
---
## Goal
{one sentence}

## Scope
### In
- {what we're building}
### Out
- {what we're NOT building}

## Requirements
- R1: ...
- R2: ...

## Acceptance Criteria
- AC1: {verifiable, maps to R1}
- AC2: {verifiable, maps to R2}

## Technical Notes
{key decisions from council synthesis}
```

Show spec as FYI → **proceed immediately to Step 3**.

---

## Step 2C: Direct Mode

Write spec immediately — no council, no discovery.

**If code-analysis results are present** (from a static-analysis tool or Claude's own analysis of shared code):
- Map each detected smell → Requirement (e.g., God Class → R1: Extract responsibilities)
- Map each suggested refactoring → AC (e.g., Extract Method → AC1: each method ≤ 20 lines, single responsibility)
- Use the analysis output as authoritative source — do NOT re-derive from raw request

**Otherwise:** derive `goal_slug`, Requirements, and AC directly from the request.

Write `$HARNESS_DIR/specs/SPEC-{timestamp}.md` with `status: approved`. Show as FYI → **proceed immediately to Step 3**.

---

## Step 3: Go Phase

Update state: `"phase": "go"`.

1. Load spec: `ls -t $HARNESS_DIR/specs/SPEC-*.md | head -1` — extract `goal_slug`, R1…, AC1…
2. Create branch: `git checkout -b feat/{goal_slug}`
3. Plan tasks — map each Requirement:
   ```
   Task 1: [desc] — satisfies: R1 — depends on: none    — modifies: [files]
   Task 2: [desc] — satisfies: R2 — depends on: Task 1  — modifies: [files]
   ```
4. Execute via subagents (Agent tool):
   - TDD: write test first → implement → green
   - `debug` skill on test failure; `verify` skill before done
   - `run_in_background: true` for independent tasks
   - `isolation: "worktree"` only if parallel tasks modify overlapping files

**Subagent states:**

| State | Action |
|-------|--------|
| DONE | Proceed |
| DONE_WITH_CONCERNS | Review — auto-escalate security/data/breaking issues |
| NEEDS_CONTEXT | Ask user, then resume |
| BLOCKED | Try one alternative. If still blocked, skip and report |

5. Integrate: run full test suite, verify each AC, fix failures.

**Go Report:**
```
## Go Report
- Spec: SPEC-{timestamp} ({goal_slug})
- Branch: feat/{goal_slug}
- Requirements: R1 ✅, R2 ✅, ...
- AC verified: AC1 ✅, AC2 ✅, ...
- Tests: X/Y passing
- Subagents: X DONE, Y CONCERNS, Z BLOCKED
```

Push `{"phase": "go", "status": "complete"}` to `phase_history` → **Step 4**.

---

## Step 4: Check Phase

Update state: `"phase": "check"`.

```bash
git diff --stat $(git merge-base HEAD $BASE_BRANCH)
git diff --name-only $(git merge-base HEAD $BASE_BRANCH)
```

Classify changed files by scope: API · Frontend · Backend · Database · Infra · Docs · Tests.

**Launch 3 core agents in parallel** (`run_in_background: true`):
1. **Reviewer** — code quality, logic, style, test coverage, spec Requirements coverage
2. **Auditor** — security (OWASP Top 10) + performance (N+1, leaks)
3. **Test runner** — full test suite, AC verification, coverage delta

**Conditional scope checks:**
- API: contract testing, request validation
- Frontend: accessibility, semantic HTML
- Database: migration safety, rollback plan
- Infra: config validation, secret detection

**Check Report:**
```
## Check Report
- Spec: SPEC-{timestamp} ({goal_slug})
- Branch: {branch}
- Scopes: [API, Backend, Tests, ...]
- Code Quality: PASS/WARN/FAIL
- Security:     PASS/WARN/FAIL
- Performance:  PASS/WARN/FAIL
- Tests:        X/Y passing, Z% coverage
- R1: ✅/❌  R2: ✅/❌
- AC1: ✅/❌  AC2: ✅/❌
### Action Items
1. [blocker or warning]
```

**Store full check report text in `check_report` field of pipeline state** — must survive context compaction for Ship phase.

→ **Step 5**.

---

## Step 5: Verdict

| Result | Action |
|--------|--------|
| All PASS + all AC ✅ | Push `{"phase": "check", "status": "pass"}` → **Step 6** |
| WARN | Log warnings, auto-proceed → **Step 6** |
| FAIL or AC missing | Increment `check_fail_count` |

**On FAIL — if `check_fail_count < 3`:**
1. Read Action Items from check report
2. Plan targeted fix tasks per blocker
3. Execute via subagents (TDD + debug + verify)
4. Return to **Step 4**

**On FAIL — if `check_fail_count >= 3`:** set `"status": "paused"`.

> **Flow paused** — 3 check cycles failed. Decide:
> - **"continue"** — another fix cycle (increments `max_retries`)
> - **"abort"** — stop, set `"status": "aborted"`

---

## Step 6: Ship

Update state: `"phase": "ship"`.

**Gate:** check report must exist and show PASS/WARN. Missing → STOP.

**6a. Isolated integration test** — launch agent with `isolation: "worktree"`:
- Full build from scratch · complete test suite · linter + formatter
- Fail → STOP. Do NOT create PR.

**6b. Git hygiene:**
- All changes committed (Conventional Commits)
- Rebase on latest base branch if needed
- Squash fixup commits if appropriate

**6c. Create PR (GitHub):**
```bash
gh pr create \
  --base "$BASE_BRANCH" \
  --title "<goal from spec>" \
  --body "## Summary
<Goal>

## Spec
- ID: SPEC-{timestamp}
- Pipeline: PIPELINE-{id}
- Requirements: R1, R2, ...

## Changes
<bullet list>

## Acceptance Criteria Verified
- AC1: ✅  AC2: ✅

## Check Report
<full check report>

## Test Plan
- [ ] Unit tests pass
- [ ] Integration tests pass
- [ ] Manual verification done"
```
> Default host is GitHub (`gh`). On a non-GitHub remote, substitute its PR CLI — e.g. GitLab `glab mr create`, Bitbucket `bb pr create`, AWS CodeCommit `aws codecommit create-pull-request`.

**6d. CI:** 브랜치 보호/승인 규칙 확인. PR 생성 후 리뷰어에게 승인 요청.

**Ship Report:**
```
## Ship Report
- Spec: SPEC-{timestamp} ({goal_slug})
- PR: <URL>
- CI: PASS/FAIL
- Ready to merge: YES/NO
```

Push `{"phase": "ship", "status": "complete"}` to `phase_history`.

---

## Step 7: Flow Complete

Update state: `"phase": "complete"`, `"status": "complete"`.

**Consolidated Report:**
```
## Flow Complete
- Pipeline: PIPELINE-{id}
- Mode: {interactive|council|direct}
- Spec: SPEC-{timestamp} ({goal_slug})
- Branch: feat/{goal_slug}
- PR: {URL}
- Duration: {started_at → now}

| Phase | Status   | Retries           |
|-------|----------|-------------------|
| Spec  | approved | 0                 |
| Go    | complete | 0                 |
| Check | PASS     | {check_fail_count} |
| Ship  | complete | 0                 |

### Key Decisions
{from council/direct synthesis}

### Go Report     {embedded}
### Check Report  {embedded}
### Ship Report   {embedded}
```

### Step 7a: Evolve (signal surface — non-mutating)

PR created + CI green → surface evolution signals. This does NOT auto-apply anything:
applying a change requires the conversational `/harness/evolve` cycle (human gate).

1. Run `harness evolve` — internal signals (usage, drift, churn) for this cycle
2. Note failure patterns, weak tools, weak file types observed during this flow
3. Report them as candidates only — nothing is auto-seeded

```
## Evolve Signals
- Patterns detected: {list or "none"}
- Candidates for /harness/evolve: {list or "none"}
- Trend: {improving | stable | declining}
```

Push `{"phase": "evolve", "status": "complete"}` to `phase_history`.

**Flow complete. Run `/harness/evolve` to review the candidates in dialogue and decide.**

---

## Red Flags
- Skipping mode selection without code-analysis results present
- Proceeding past spec without `status: approved`
- Continuing after 3 check failures without user consent
- Skipping isolated integration test before PR
- Shipping with FAIL on any security check item
- Losing `check_report` between phases
- Creating PR without full check report in body
