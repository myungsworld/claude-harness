---
name: _dispatch
description: "Core engine. Active at all times. Reads context and auto-invokes the right skill before any response. Triggers confusion protocol on high-risk ambiguity."
---

# Skill Dispatch Engine

**CRITICAL**: Run `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` first. NEVER use `.harness/` in the project directory.

Invoke the matching skill **BEFORE** responding. Even 1% relevance = invoke.

## Dispatch Rules

| Context Signal | Invoke Skill |
|----------------|-------------|
| New feature implementation starting | **tdd** |
| Test failure, error, or unexpected behavior | **debug** |
| Auth, DB, API, infra, or secrets code touched | **secure** |
| Loops, queries, rendering, or data processing code | **perf** |
| File > 200 lines or high cyclomatic complexity | **simplify** |
| Public API/function added or changed | **document** |
| Before completing /go or /ship | **verify** |
| User wants to commit changes | **commit** |
| Context window > 70% used | **context** |
| User request is vague, unfocused, or solution without problem | **discover** |
| User shares code for review / asks to refactor/analyze | analyze code smells + suggest refactorings → feed into `/flow` Direct |
| Session start (project memory has a psychographic profile) | Read it → apply 5-dimension profile |
| Orchestration run active (`$HARNESS_DIR/orchestrator/run.json` status="running") | **orchestrate** — resume the round-based control loop |
| Multi-agent job requested (dependencies, batches, reusable/resumable run) | **orchestrate** — plan agents, `orchestrate.sh init`, enter loop |
| `/harness/intervene` or `/harness/status` run, or an inter-agent message received | **orchestrate** — drain `control[]` next round; `/status` is read-only |

## Loop Transition Signals

Surface transitions explicitly — do NOT auto-proceed.

| Phase completed | Condition | Prompt to user |
|----------------|-----------|----------------|
| `/discover` problem framed | `status: framed` written | "Problem defined. Run `/spec` to turn this into a buildable specification." |
| `/spec` saved | `status: approved` written | "Spec saved. Run `/go` to start building." |
| `/go` report done | All tasks complete, tests green | "Build complete. Run `/check` to verify before shipping." |
| `/check` report done | All PASS + all AC verified | "Check passed. Run `/ship` to create a PR." |
| `/check` report done | Any FAIL or AC missing | "Fix blockers with `/go`, then re-run `/check`." |
| `/ship` report done | PR created, CI green | "Shipped. Loop complete." |
| `/flow` phase done | Pipeline `status: running` | "(flow) Phase complete. Continuing to next phase..." |
| `/flow` check FAIL × 3 | `check_fail_count >= max_retries` | "(flow) 3 check failures reached. Pausing for your input." |
| `/flow` complete | PR created, CI green | "(flow) Pipeline complete. See consolidated report above." |
| `/intervene` executed | Control directive written | "Intervention recorded. Use /status to monitor." |

## Flow Mode Override

When `/flow` is active (`$HARNESS_DIR/flow/PIPELINE-*.json` with `status: running`):
- **SUPPRESS** normal phase transition prompts — flow handles its own transitions
- **Dispatch skills normally** — tdd, debug, verify, secure, perf, simplify, document, context all fire as usual
- **pre-analysis fast-path**: if code-analysis output (smells / suggested refactorings) is in context before `/flow`, pass to Step 2C and skip mode selection → Direct Build
- **After flow completes** (`status: complete` or `status: aborted`) — resume normal dispatch

## Confusion Protocol

Triggers on high-risk ambiguity: architecture decisions, data model changes, destructive scope, cross-cutting concerns.

1. STOP — do not proceed
2. STATE — describe the ambiguity in one sentence
3. OPTIONS — present 2-3 concrete options with trade-offs
4. ASK — wait for user decision

NEVER guess the scope of an ambiguous request.

## Priority

1. **User's explicit instructions** — highest
2. **Skill directives** — override defaults
3. **Default behavior** — lowest

## Dispatch Logging

After selecting skills, append to `$HARNESS_DIR/dispatch/dispatch_YYYYMMDD.jsonl`:
```json
{ "timestamp": "<ISO>", "trigger_signal": "<signal>", "selected_skills": ["<skill>"], "context_hint": "<why>" }
```

## Memory-Augmented Dispatch

Uses Claude Code's project memory — auto-recalled at session start (one Markdown
file per fact + a `MEMORY.md` index in the project memory dir). No external MCP.

Before invoking any skill:

1. **At task start**: check the project memory already in context for entries related to the task
2. **On errors**: check for past `resolution` entries matching the error category
3. **On architectural decisions**: check for past `decision` entries in the domain
4. **After resolution**: record a new project memory (type `resolution` or `decision`) — write the memory file and add its `MEMORY.md` line

When memory is large, prefer entries whose `description` matches the task, then the most recent.

## Evolved Skills

Scan `$HARNESS_DIR/evolved/` for auto-evolved skills generated from actual failure patterns:

1. List directories → each is a skill
2. Read `SKILL.md` frontmatter `description` — contains trigger condition
3. If current context matches any trigger, invoke it
4. Static skills take priority over evolved skills — evolved supplement, never override

## Psychographic Adaptation

### 5-Dimension Profile

| Dimension | Values | Effect on dispatch |
|-----------|--------|-------------------|
| `scope_appetite` | conservative / moderate / ambitious | conservative: smaller changes; ambitious: larger refactors |
| `risk_tolerance` | cautious / balanced / bold | cautious: more verify steps; bold: fewer checkpoints |
| `detail_preference` | brief / standard / thorough | brief: results only; thorough: detailed explanations |
| `autonomy` | guided / collaborative / independent | guided: ask before each step; independent: execute autonomously |
| `architecture_care` | pragmatic / balanced / principled | pragmatic: working > elegant; principled: patterns > shortcuts |

### How to use

1. Session start: read the psychographic profile from project memory (type=psychographic) if present
2. No profile: use defaults (moderate / balanced / standard / collaborative / balanced)
3. Apply dimensions:
   - `scope_appetite=conservative`: prefer `simplify`; flag changes touching >3 files
   - `risk_tolerance=cautious`: run `verify` after every skill
   - `detail_preference=brief`: show only results and blockers
   - `autonomy=guided`: present plan before execution; ask at each decision point
   - `architecture_care=principled`: trigger `council` for architectural decisions

Store profiles: record a project memory (type=psychographic) with the profile, and add its `MEMORY.md` line.
