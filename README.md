# claude-harness

A **self-improving governance framework + development pipeline** for AI-assisted development.

It does two things:

1. **Drives the work** — a `spec → go → check → ship` pipeline of slash commands, sub-agents, and skills that take a requirement from idea to reviewed PR with TDD, parallel review, and quality gates.
2. **Governs and improves itself** — manages multi-stack project templates, enforces quality gates via git hooks, and **automatically evolves** by watching external ecosystem changes and internal usage patterns — with human approval on every change.

## How It Works

```
                    ┌──────────────────────┐
                    │    claude-harness     │
                    │    (this repo)        │
                    └──────────┬───────────┘
                               │
              ┌────────────────┼────────────────┐
              ▼                ▼                 ▼
       ┌────────────┐  ┌────────────┐   ┌─────────────┐
       │  External   │  │  Internal   │   │  Templates   │
       │  Watch      │  │  Evolve     │   │  & Hooks     │
       │             │  │             │   │              │
       │ Web docs    │  │ Usage logs  │   │ Go/Node/Py/  │
       │ Releases    │  │ Drift map   │   │ Rust/Flutter  │
       │ Packages    │  │ Error ptrns │   │              │
       └──────┬─────┘  └──────┬─────┘   └──────┬──────┘
              │                │                 │
              ▼                ▼                 ▼
       ┌─────────────────────────────────────────────┐
       │        /harness/evolve cycle                 │
       │  (conversational — findings reviewed one by  │
       │   one; decisions: apply / defer / dismiss)   │
       └──────────────────┬──────────────────────────┘
                          │
                          ▼
                 Updated harness → synced to all projects
```

### Two axes of self-improvement

| Axis | Source | Example |
|------|--------|---------|
| **External Watch** | Web docs, GitHub releases, package registries | "Next.js 15 changed ESLint config structure" |
| **Internal Evolve** | Usage logs, template drift, error patterns | "This command hasn't been used in 30 days" |

## Quick Start

```bash
# 1. Clone
git clone https://github.com/myungsworld/claude-harness.git
cd claude-harness

# 2. Install globally (hooks + commands)
make install

# 3. Set scope (which projects are governed)
# Edit ~/.claude-harness/config:
#   SCOPE_PARENTS=("$HOME/projects")

# 4. Bootstrap a project
./scripts/bootstrap.sh --type node /path/to/my-project

# 5. Register it
make register P=/path/to/my-project

# 6. Check compliance
make audit DIR=/path/to/my-project
```

## Features

### Development Pipeline

A complete idea-to-PR workflow, runnable phase-by-phase or end-to-end via `/harness/flow`:

```
/harness/discover → /harness/spec → /harness/go → /harness/check → /harness/ship
   (clarify)         (requirements)   (TDD build)   (parallel QA)    (PR + gate)
                                          │              │
                                  ┌───────┴──────┐  ┌────┴─────────────┐
                                  │ epic-builder │  │ code-reviewer    │
                                  │ (TDD agents) │  │ security-reviewer│
                                  └──────────────┘  │ test-advisor     │
                                                     │ + epic-auditor   │
                                                     └──────────────────┘
```

| Command | Role |
|---------|------|
| `/harness/discover` | Probe a vague request (5 Whys / JTBD) into a clear problem |
| `/harness/spec` | Numbered Requirements + Acceptance Criteria → `SPEC-{ts}.md` |
| `/harness/go` | Map requirements to tasks, build via TDD sub-agents (parallel, worktree-isolated) |
| `/harness/check` | Parallel verification: reviewer + auditor + test runner, scope-based gates |
| `/harness/ship` | Eval gate → PR creation (GitHub by default) |
| `/harness/team` | Design/hire an agent team for `/go` to use |
| `/harness/flow` / `/harness/orbit` | Autonomous pipeline: spec → go → check → ship → evolve |

Daily helpers: `/harness/work`, `/harness/debug`, `/harness/test`, `/harness/review`, `/harness/refactor`, `/harness/docs`, `/harness/audit`, `/harness/setup`.

**Sub-agents** (`agents/`): planner, code-reviewer, security-reviewer, test-advisor, evaluator, api-contract, db-migrate, perf, refactoring-advisor, and the `epic-*` team (builder/planner/reviewer/auditor).

**Skills** (`skills/harness/`): council, tdd, commit, verify, context, simplify, secure, debug, debug-sandbox, discover, document, deps-audit, api-scanner, perf, test-gen, test-impact, refactor-sandbox, agent-introspection, the `_dispatch` auto-router, the `orchestrate` control loop, plus the security trio **threat-model → vuln-scan → triage** (attack-surface analysis → 4-dimension scan → attacker-perspective validation).

> The pipeline ships with a **generic security baseline** (secret/PII/injection detection deferring to each project's `.gitleaks.toml`) and "critical-path" review heuristics — no organization-specific compliance baked in. The security skills carry no fixed compliance rules; if a project declares a regime (PCI-DSS, GDPR, …) they honor its fixed severities.

### Multi-Agent Orchestration

Where `/harness/flow` spawns sub-agents inline and forgets them, the **orchestrate** engine runs a fleet of sub-agents over a dependency graph with **resumable, steerable, on-disk state** (`$HARNESS_DIR/orchestrator/run.json`). A run survives context compaction, can be inspected any time, and can be steered between rounds.

```
spawn ready batch → collect results → [ROUND BOUNDARY: human /intervene] → next batch
```

| Piece | Role |
|-------|------|
| `orchestrate` skill | The control loop — spawns dependency-ordered batches round by round, relays inter-agent messages, pauses at each round boundary |
| `/harness/status` | Read-only dashboard of the active run (per-agent glyphs, deps, queued interventions, deadlock warnings) |
| `/harness/intervene` | Queue a directive — `retry` / `block` / `add` / `edit` / `note` / `abort` — applied at the next round boundary |
| `scripts/orchestrate.sh` | Owns **all** state mutation (dependency math, status transitions); `run.json` is never hand-edited |

Intervention is **round-based, not live**: runtime sub-agents run to completion, so a directive takes effect on the *next* round, not the running one.

### Active Hooks

Beyond the session lifecycle, install wires event hooks into `~/.claude/settings.json`. All are **scope-gated** (opt-in via `~/.claude-harness/config` / `projects`) and fail-open:

| Hook | Event | Purpose |
|------|-------|---------|
| `post-edit.sh` | PostToolUse (Write/Edit) | Generic secret/PII scan — blocks on private keys, cloud keys, card PANs |
| `post-edit-lint.sh` | PostToolUse (Write/Edit) | Fast per-file lint/format hint (2s cap, never blocks) |
| `audit-log.sh` | PostToolUse (Write/Edit/Bash) | Appends edits + commands to a daily JSONL audit log |
| `pre-commit-reminder.sh` | PreToolUse (git commit) | Suggests ARCHITECTURE/DECISION/AGENTS.md updates for staged changes |
| `pre-dangerous-cmd.sh` | PreToolUse (Bash) | Hard-blocks `rm -rf /`, force-push to protected branches, `--no-verify`, destructive SQL, `chmod 777`; extensible via `guard-rules.yaml` |
| `pre-compact.sh` | PreCompact | Snapshots PII-free working state for post-compaction resume |
| `stop-doc-update.sh` | Stop | Prompts doc updates when architecture/dep files changed |

Extra block/warn rules live in `~/.claude-harness/guard-rules.yaml` (global) or `.harness-guard-rules.yaml` (project-local).

### Multi-Stack Templates

Golden patterns for 5 stacks, each with tailored lefthook hooks and AI collaboration guides. Every stack also gets a shared **commit-msg** hook (Conventional Commits validation + `Co-Authored-By: Claude` stripping):

| Stack | Pre-commit | Pre-push |
|-------|-----------|----------|
| **Go** | gitleaks + gofmt | go vet + go test |
| **Node** | gitleaks | eslint + jest (selective) |
| **Python** | gitleaks | ruff + mypy + pytest (selective) |
| **Rust** | gitleaks + rustfmt | clippy + cargo test |
| **Flutter** | gitleaks + dart format | flutter analyze + test (selective) |

All hooks follow the non-interactive contract (`CI=1`, `exec </dev/null`, `npx --no-install`, direct binaries) so they never hang a TTY-less `git push`.

### Watch System (External Signals)

Register sources in `watchlist/watchlist.yaml`:

```yaml
sources:
  - id: claude-code-docs
    type: web
    urls: ["https://code.claude.com/docs"]
    focus: ["hooks API changes", "new tools"]
    affects: ["hooks/*"]
    interval_days: 7
```

Session start prints which sources are overdue. Run `/harness/evolve` to work through them in a conversation with Claude.

### Evolve System (Internal Signals)

Session-end hooks silently collect command/hook usage frequency, error patterns, and template drift across projects. `/harness/evolve` picks these up as findings during a cycle.

### Human Gate (the evolve cycle)

**Nothing is ever auto-applied.** `/harness/evolve` starts a conversation: Claude walks through each finding (one at a time), gives a recommendation, and the user decides `apply` / `defer` / `dismiss` in dialogue. When the conversation ends, a single log lands in `watchlist/cycles/<date>.md`. The next `/harness/evolve` starts fresh.

## Project Structure

```
claude-harness/
├── commands/harness/     # Slash commands (discover/spec/go/check/ship/flow/…)
├── agents/               # Sub-agents (planner, reviewers, epic-* team)
├── skills/harness/        # Auto-invoked skills (council, tdd, verify, …)
├── hooks/                # Auto-executed (session lifecycle + tool events)
│   ├── _scope.sh         # Scope gating (opt-in)
│   ├── session-start.sh  # Context injection + watch trigger
│   ├── session-end.sh    # Signal collection
│   ├── post-edit*.sh     # Secret/PII scan + lint hint (PostToolUse)
│   ├── pre-*.sh          # Dangerous-cmd block, commit reminder, compaction snapshot
│   ├── audit-log.sh      # Tool-usage JSONL log
│   └── stop-doc-update.sh# Doc-update prompt on Stop
├── scripts/
│   ├── install.sh        # Global installation (symlinks + settings.json hooks)
│   ├── bootstrap.sh      # Template application
│   ├── audit.sh          # Compliance check
│   ├── orchestrate.sh    # Orchestration state machine (run.json mutation)
│   ├── affected-packages.sh   # Changed-file → test targets (selective runs)
│   ├── validate-templates.sh  # Template {{VAR}} ↔ bootstrap.sh consistency
│   ├── watch-check.sh    # Watch execution
│   └── snapshot-diff.sh  # Baseline + diff emission (consumed by /harness/evolve)
├── tests/                # Bash test suite (run.sh + test-*.sh; `make test-bash`)
├── templates/
│   ├── common/           # Shared (gitleaks, guard-rules, managed-mcp, docs)
│   └── {go,node,python,rust,flutter}/   # lefthook (pre-commit + commit-msg + pre-push) + AGENTS.md
├── watchlist/
│   ├── watchlist.yaml    # Watch source registry
│   ├── snapshots/        # Point-in-time snapshots (diff baselines)
│   ├── cycles/           # Append-only evolve cycle logs
│   └── state/            # Signal accumulation
├── AGENTS.md             # AI agent guide
└── Makefile              # Common operations
```

## Make Targets

```
make help           # Show all targets
make install        # Global install (hooks + commands)
make audit          # Audit current directory
make regression     # Audit all registered projects
make validate       # Dry-run all 5 stack templates
make lint           # Bash syntax check (hooks + scripts + tests)
make test-bash      # Run the bash test suite (tests/run.sh)
make test           # lint + validate + bash tests
make register P=..  # Register a project
make watch-status   # Show watch sources status
```

## Design Principles

1. **Governance as Code** — Quality standards maintained by system, not convention
2. **Self-Improving** — Both external (ecosystem) and internal (usage) feedback loops
3. **Human-in-the-Loop** — Automation proposes, human decides
4. **Idempotent** — Every script safe to re-run, backups created before overwrites
5. **Opt-in Scope** — Only governs explicitly registered projects
6. **Multi-Stack** — One harness, five language ecosystems

## Background

Built from patterns validated across 5 production projects in a fintech environment. The template system, hook architecture, and self-improvement engine are battle-tested — this repo provides the generic, organization-agnostic framework.

## License

MIT
