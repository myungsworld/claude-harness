---
name: orchestrate
description: "Multi-agent control loop. Activates when an orchestration run is active ($HARNESS_DIR/orchestrator/run.json status=running) or a run is being started. Spawns dependency-ordered agent batches round by round, relays inter-agent messages, and pauses at each round boundary for human /intervene. Promotes flow/orbit's ad-hoc subagent spawning into a resumable, steerable engine."
---

# Orchestrate — Multi-Agent Control Loop

A **reusable, resumable, steerable** engine for running a fleet of subagents with
dependencies. Where `/flow` spawns subagents inline and forgets them, orchestrate
keeps all state on disk (`run.json`) so a run survives context compaction, can be
inspected with `/status`, and can be steered between rounds with `/intervene`.

**CRITICAL**: Run `HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"` first.
NEVER use `.harness/` in the project directory.

All state mutations go through `scripts/orchestrate.sh` (installed at
`$HARNESS_DIR/scripts/orchestrate.sh`) — never hand-edit `run.json`. The script owns
the dependency math and status transitions; this skill is the loop that calls it.

## Honest scope (v1)

Runtime subagents **run to completion** — there is no way to interrupt one mid-flight.
So intervention is **round-based, not real-time**:

```
spawn a batch  →  collect results  →  [ROUND BOUNDARY: human /intervene here]  →  next batch
```

Real-time mid-agent steering is **out of scope**. Anything a human wants to change
takes effect on the *next* round, not the running one. Say this plainly to the user
rather than implying live control.

> Backend note: this environment also has a deterministic `Workflow` tool. It is **not**
> used here — it is specific to this session (not portable to end-user projects) and is
> built to run a whole script autonomously, which fights the round-pause-for-human model.
> The file-based `run.json` loop is the portable, inspectable engine. Revisit Workflow
> only if a future variant needs raw throughput and gives up the human-gate-per-round.

## State layout

```
$HARNESS_DIR/orchestrator/
├── run.json              # the "job board" — agents[], control[], round, status
├── messages.jsonl        # append-only inter-agent notes (relayed into prompts)
└── outputs/<run-id>/     # each agent's result body; run.json holds only the path
```

`run.json` shape (see `scripts/orchestrate.sh init` for the authoritative writer):

```json
{
  "id": "20260701-1530",
  "goal": "one sentence",
  "status": "running",              // running | paused | done | aborted
  "round": 0,
  "agents": [
    { "id": "a1", "task": "...", "deps": [],
      "status": "pending",          // pending → running → done | blocked
      "output_ref": null, "started_at": null, "finished_at": null }
  ],
  "control": [                       // intervention queue, drained each round
    { "id": "c1", "at": "ISO", "action": "retry",
      "target": "a2", "note": null, "applied": false }
  ],
  "started_at": "ISO", "updated_at": "ISO"
}
```

## Starting a run

1. Turn the goal into a **plan**: a JSON array of agents with `id`, `task`, `deps`.
   Derive `deps` from real ordering needs (a reviewer depends on the builder; parallel
   builders have no deps). Write it to a temp file, e.g. `$HARNESS_DIR/orchestrator/plan.json`.
2. `orchestrate.sh init --goal "<goal>" --plan <plan.json> [--id <id>]`
3. Enter the control loop below.

If `run.json` already exists with `status: running`, **do not re-init** — resume the
loop from step 1 (this is the compaction-recovery path).

## Control loop

Repeat until `state` prints `done` or `aborted`:

1. **Drain interventions** — `orchestrate.sh apply-control`. This applies every queued
   `/intervene` directive (retry / block / add / edit / abort) to the board.
2. **Check terminal state** — `orchestrate.sh state`:
   - `done` → all agents finished. Report and stop.
   - `aborted` → a human abort landed. Report and stop.
   - `paused` → nothing runnable but not all done (a blocked agent or dependency
     deadlock). **Stop and ask the human**: retry/unblock via `/intervene`, or accept
     and abort. Do not silently spin.
   - `running` → continue.
3. **Find the ready batch** — `orchestrate.sh next` prints the agent ids whose deps are
   all `done`. These run **concurrently** this round.
4. **Spawn the batch** — for each ready id, launch an Agent (`run_in_background: true`
   for independent agents). Each agent prompt must include:
   - its `task`,
   - the **outputs of its deps** (read each dep's `output_ref` file),
   - its **inbox**: `orchestrate.sh relay --to <id>` (messages addressed to it or `all`).
   Mark it running: `orchestrate.sh mark <id> running`.
5. **Collect results** — when an agent returns:
   - write its result body to `outputs/<run-id>/<id>.md`,
   - `orchestrate.sh mark <id> done --output <that path>` (or `blocked` if it failed),
   - if the agent emitted messages to peers, append each with
     `orchestrate.sh message --from <id> --to <peer|all> --text "<...>"`.
6. **Round boundary (human gate)** — `orchestrate.sh advance-round`, then surface a
   one-screen summary (or tell the user to run `/status`) and pause:
   > "Round N done. Run `/intervene` to steer, or say continue for the next batch."
   Honor the psychographic `autonomy` dimension: `independent` may auto-continue when no
   interventions are queued; `guided`/`collaborative` should wait for the user.
7. Loop back to step 1.

## Inter-agent messages

`messages.jsonl` is append-only; never edit it. An agent "talks" to a peer by returning
a short tail you parse into `orchestrate.sh message`. When you spawn agent X, its inbox
(`relay --to X`) is injected so the next agent sees what upstream agents decided — e.g.
"schema uses snake_case", "auth moved to middleware". A human note (`/intervene` with
`--action note`) rides the same channel as `from: human`.

## Commands this skill pairs with

- `/harness/status` — read-only dashboard of the current `run.json`.
- `/harness/intervene <directive>` — queues a control directive for the **next** round.

## Red flags

- Hand-editing `run.json` or `messages.jsonl` instead of using `orchestrate.sh`.
- Spawning an agent whose deps aren't all `done` (bypassing `next`).
- Implying live mid-agent control — intervention is round-based only.
- Spinning on `paused` without asking the human.
- Losing a dep's output before the dependent agent reads it (always persist to
  `outputs/<run-id>/` and record `output_ref`).
