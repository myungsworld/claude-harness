# Changelog

All notable changes to claude-harness will be documented in this file.

## [Unreleased]

### Added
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
