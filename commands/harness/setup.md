# /harness/setup — Project Initialization & Status

Initializes projects with claude-harness standards and checks multi-project status.

## Usage

```
/harness/setup init     # Apply standard files/hooks to the current project
/harness/setup sync     # Migrate/sync local hooks to the latest standard
/harness/setup status   # View status dashboard for all registered projects
```

## Procedures

### `setup init` (Bootstrap)
1. Detect project type (Go, Node, Python, Rust, Flutter).
2. Deploy `.gitleaks.toml`, `lefthook.yml`, `AGENTS.md` (from `templates/`).
3. Set up per-repo `core.hooksPath`.
4. Ask user for confirmation (runs `--dry-run` first).

### `setup sync` (Sync to Latest)
1. Run `install.sh` — refresh global assets (`~/.claude/` hooks, commands, skills, agents, rules, AGENTS.md).
2. Run `bootstrap.sh --sync` on the current project — update common files (`.gitleaks.toml`, `.claude/rules/*`, `.gitignore` patch, hooks) without touching type-specific files or user-managed docs.
3. Report diff summary.

### `setup status` (Global Dashboard)
1. Iterate over registered projects (from `~/.claude-harness/projects`).
2. Show compliance pass/fail, last audit date, and current git branch.
