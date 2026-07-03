# Changelog

All notable changes to claude-harness will be documented in this file.

## [Unreleased]

### Added
- **Multi-agent orchestration** subsystem: a resumable, steerable control loop
  over a dependency graph of sub-agents with on-disk state
  (`$HARNESS_DIR/orchestrator/run.json`). The `orchestrate` skill drives the
  round-by-round loop; `scripts/orchestrate.sh` owns all state mutation;
  `/harness/status` (read-only dashboard) and `/harness/intervene`
  (retry/block/add/edit/note/abort, applied at the next round boundary) steer it.
  Intervention is round-based — runtime sub-agents run to completion. Covered by
  `tests/test-orchestrate.sh`.
- **Bash test suite** (`tests/`): `run.sh` runner plus `test-*.sh` cases
  (guard-rules, session-start/end, orchestrate); wired into `make test-bash`
  and `make test`.
- **Event hooks** ported from osn-harness (de-branded, scope-gated, fail-open):
  `post-edit.sh` (generic secret/PII block — private keys, cloud keys, card PANs),
  `post-edit-lint.sh` (per-file lint hint), `audit-log.sh` (tool-usage JSONL),
  `pre-commit-reminder.sh` (doc-update reminder), `pre-dangerous-cmd.sh`
  (`rm -rf /` / force-push / `--no-verify` / destructive SQL / `chmod 777` blocker,
  extensible via `guard-rules.yaml`), `pre-compact.sh` (working-state snapshot),
  `stop-doc-update.sh` (Stop-hook doc prompt). `install.sh` now registers all
  hooks into `settings.json` using the event-keyed format, migrating the legacy
  array format and preserving user-added hooks.
- **Security skills** (`skills/harness/`): `threat-model`, `vuln-scan`, `triage`
  — attack-surface analysis → 4-dimension scan → attacker-perspective validation.
  No fixed compliance rules; they honor a project's declared regime if any.
- **Scripts**: `affected-packages.sh` (changed-file → selective test targets),
  `validate-templates.sh` (`{{VAR}}` ↔ `bootstrap.sh` consistency check).
- **Templates** (`templates/common/`): `guard-rules.yaml` (YAML-externalized guard
  rules, installed to `~/.claude-harness/guard-rules.yaml`), `managed-mcp.json`
  (default-deny MCP policy).
- **lefthook**: all 5 stack templates gained a shared `commit-msg` hook
  (Conventional Commits validation + `Co-Authored-By: Claude` stripping).

- Development pipeline ported from osn-harness (company-specific compliance
  stripped, made portable).
  - **Commands** (`commands/harness/`): `discover`, `spec`, `go`, `check`,
    `ship`, `team`, `flow`, `orbit`, plus daily helpers `work`, `debug`, `test`,
    `review`, `refactor`, `docs`, `audit`, `setup`.
  - **Agents** (`agents/`): `planner`, `code-reviewer`, `security-reviewer`,
    `test-advisor`, `evaluator`, `api-contract`, `db-migrate`, `perf`,
    `refactoring-advisor`, `epic-{builder,planner,reviewer,auditor}`.
  - **Skills** (`skills/harness/`): `council`, `tdd`, `commit`, `verify`,
    `context`, `simplify`, `secure`, `debug`, `debug-sandbox`, `discover`,
    `document`, `deps-audit`, `api-scanner`, `perf`, `test-gen`, `test-impact`,
    `refactor-sandbox`, `agent-introspection`, `_dispatch`.
  - FSS/PAN/RRN/KTFC and payment-domain logic replaced with a generic
    secret/PII/injection security baseline and "critical-path" framing;
    CodeCommit/region-lock replaced with GitHub (`gh`) defaults; external
    LLM/SaaS infra prohibitions removed.
  - Excluded as org-specific: `onboarding`, `osn`, `harness-init`, `batch-audit`.
  - `install.sh` now symlinks `skills/harness/`; README + AGENTS.md document the
    pipeline.

### Changed
- `/harness/evolve` redesigned as a conversational cycle. Findings are reviewed
  individually in dialogue; Claude no longer pre-assigns priorities or decides
  `defer` on the user's behalf. Only one slash-command form remains
  (`/harness/evolve` — no flags).
- `watchlist/proposals/` replaced by `watchlist/cycles/` (append-only logs, one
  per cycle; no persistent pending state).
- `scripts/evolve.sh` slimmed to the internal-signal helper only. Removed
  `_phase_propose`, `_list`, `_show`, `_update_status` and the `--apply` /
  `--dismiss` / `--defer` actions.
- `scripts/install.sh` creates a harness-owned Python venv at
  `~/.claude-harness/venv/` with PyYAML, and `watch-check.sh` /
  `snapshot-diff.sh` prefer that interpreter.
- `scripts/install.sh` seeds user-preference memory files on every install
  (idempotent).

## [0.1.0] - 2026-04-14

### Added
- Initial project skeleton
- `watchlist/watchlist.yaml` — external source watch registry
- `hooks/session-start.sh` — auto watch check + context injection
- `hooks/session-end.sh` — internal signal collection
- `scripts/install.sh` — global hook + command installation
- `scripts/bootstrap.sh` — idempotent template application
- `scripts/audit.sh` — compliance check
- `scripts/watch-check.sh` — watch execution logic
- Multi-stack templates: Go, Node, Python, Rust, Flutter
- Snapshot + diff pipeline with human gate on all changes
