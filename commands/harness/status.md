---
description: "Read-only dashboard for the active orchestration run. Renders $HARNESS_DIR/orchestrator/run.json: round, per-agent status (pending/running/done/blocked) with dependencies, queued interventions, and any deadlock/blocked warnings. Never mutates state."
---

# /harness/status — Orchestration Dashboard

Shows the current state of the active orchestration run at a glance. **Read-only** — it
never changes `run.json`. Use it between rounds to decide whether to `/harness/intervene`
or let the run continue.

**CRITICAL**: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` first.

## Usage

```
/harness/status        # dashboard for the active run
```

## Procedure

1. **Preflight:**
   ```bash
   HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"
   test -f "$HARNESS_DIR/orchestrator/run.json" \
     || { echo "No active orchestration run."; exit 0; }
   ```
2. **Render the dashboard:**
   ```bash
   "$HARNESS_DIR/scripts/orchestrate.sh" status
   ```
   This prints:
   - run id, goal, overall status, current round;
   - each agent with a glyph (`○` pending · `◐` running · `●` done · `✗` blocked),
     its dependencies, a task snippet, and a `READY` tag when its deps are satisfied;
   - queued interventions not yet applied;
   - a `Blocked agents:` line if any agent is blocked.
3. **Optional — overall state word** (for deciding next action):
   ```bash
   "$HARNESS_DIR/scripts/orchestrate.sh" state   # running | paused | done | aborted
   ```
4. **Interpret for the user, plainly:**
   - `running` with a `READY` agent → the next batch can spawn; continue the run.
   - `paused` → nothing runnable but not finished (a blocked agent or dependency
     deadlock). Suggest `/harness/intervene retry <id>` or `abort`.
   - `done` / `aborted` → the run is finished; summarize outcomes.

## Notes

- Purely informational; safe to run any time.
- The agent result bodies live in `$HARNESS_DIR/orchestrator/outputs/<run-id>/` — open a
  file there to read an agent's full output (the dashboard shows only the task snippet).
