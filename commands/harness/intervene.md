---
description: "Steer an active orchestration run between rounds. Queues a control directive (retry / block / add / edit / abort / note) into $HARNESS_DIR/orchestrator/run.json, applied at the start of the next round. Runtime subagents run to completion, so intervention is round-based — it never interrupts a running agent."
---

# /harness/intervene — Steer an Orchestration Run

Records a steering directive for the **currently active** orchestration run. The
directive is queued in `run.json`'s `control[]` and applied by the orchestrate loop at
the **next round boundary** — it does not touch an agent that is already running.

**CRITICAL**: `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` first.

## Usage

```
/harness/intervene retry a3            # re-run agent a3 next round
/harness/intervene block a5            # stop a5 from running (mark blocked)
/harness/intervene add a6 "write docs" # add a new agent (no deps)
/harness/intervene edit a2 "new task"  # change a2's task text
/harness/intervene note a4 "use v2 API"# drop a message into a4's inbox
/harness/intervene note all "keep it small"  # broadcast a note
/harness/intervene abort               # stop the whole run
```

## Procedure

1. **Preflight** — confirm a run exists:
   ```bash
   HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"
   test -f "$HARNESS_DIR/orchestrator/run.json" \
     || echo "No active orchestration run. Start one via the orchestrate skill."
   ```
2. **Parse the directive** into `action` + optional `target` + optional `note`:

   | Verb | action | target | note |
   |------|--------|--------|------|
   | `retry <id>` | `retry` | agent id | — |
   | `block <id>` | `block` | agent id | — |
   | `add <id> "<task>"` | `add` | new id | task text |
   | `edit <id> "<task>"` | `edit` | agent id | new task |
   | `note <id\|all> "<text>"` | `note` | recipient | message text |
   | `abort` | `abort` | — | — |

3. **Record it.** For state-changing actions:
   ```bash
   "$HARNESS_DIR/scripts/orchestrate.sh" intervene \
     --action <action> [--target <id>] [--note "<text>"]
   ```
   For `note`, also drop it on the message channel so the target agent sees it next round:
   ```bash
   "$HARNESS_DIR/scripts/orchestrate.sh" message \
     --from human --to <id|all> --text "<text>"
   ```
4. **Confirm** — echo what was queued and remind the user it lands next round:
   > "Queued: retry a3. Applies at the next round boundary. Run `/harness/status` to monitor."

## Notes

- **Round-based, not live.** A directive never stops an in-flight agent; it takes effect
  when the orchestrate loop next calls `apply-control`. This is an honest limitation of
  run-to-completion subagents, not a bug.
- **The loop owns application.** This command only *queues*. The orchestrate skill drains
  `control[]` at each round start — do not hand-edit `run.json` here.
- **No active run?** Nothing to steer. Point the user at the orchestrate skill to start one.
