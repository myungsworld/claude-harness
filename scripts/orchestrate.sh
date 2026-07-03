#!/usr/bin/env bash
# orchestrate.sh — Deterministic core for the multi-agent orchestration engine.
#
# The orchestrate SKILL.md (an LLM prompt) drives the control loop; this script
# owns every mutation of the on-disk state so the logic is testable without an
# LLM. State lives under $HARNESS_DIR/orchestrator/ (run.json + messages.jsonl +
# outputs/), mirroring how /flow checkpoints itself in flow/PIPELINE-*.json.
#
# Usage:
#   orchestrate.sh init --goal <g> [--plan <file>] [--id <id>]
#   orchestrate.sh next [--json]                 # ready-to-run agent ids
#   orchestrate.sh mark <id> <status> [--output <path>]
#   orchestrate.sh intervene --action <a> [--target <id>] [--note <t>]
#   orchestrate.sh apply-control                 # drain the control[] queue
#   orchestrate.sh message --from <f> --to <t> --text <x>
#   orchestrate.sh relay --to <id>               # inbox for one agent
#   orchestrate.sh advance-round                 # bump the round counter
#   orchestrate.sh state                         # compute + sync overall status
#   orchestrate.sh status                        # human dashboard
set -euo pipefail

HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"
ORCH_DIR="${HARNESS_DIR}/orchestrator"
RUN="${ORCH_DIR}/run.json"
MSG="${ORCH_DIR}/messages.jsonl"
OUTPUTS="${ORCH_DIR}/outputs"

if ! command -v python3 >/dev/null 2>&1; then
  echo "orchestrate: python3 required for JSON state handling" >&2
  exit 1
fi

_now() { date -u +%Y-%m-%dT%H:%M:%SZ; }

_require_run() {
  if [ ! -f "$RUN" ]; then
    echo "orchestrate: no run.json at $RUN (run 'init' first)" >&2
    exit 1
  fi
}

# ── init ─────────────────────────────────────────────────
cmd_init() {
  local goal="" plan="" id=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --goal) goal="$2"; shift 2 ;;
      --plan) plan="$2"; shift 2 ;;
      --id)   id="$2"; shift 2 ;;
      *) echo "orchestrate init: unknown arg $1" >&2; exit 2 ;;
    esac
  done
  [ -n "$id" ] || id="$(date -u +%Y%m%d-%H%M%S)"
  mkdir -p "$ORCH_DIR" "$OUTPUTS/$id"
  ORCH_GOAL="$goal" ORCH_PLAN="$plan" ORCH_ID="$id" ORCH_NOW="$(_now)" \
  ORCH_RUN="$RUN" python3 <<'PY'
import json, os
plan_path = os.environ["ORCH_PLAN"]
agents = []
if plan_path:
    with open(plan_path) as f:
        raw = json.load(f)
    for a in raw:
        agents.append({
            "id": a["id"],
            "task": a.get("task", ""),
            "deps": a.get("deps", []),
            "status": a.get("status", "pending"),
            "output_ref": None,
            "started_at": None,
            "finished_at": None,
        })
run = {
    "id": os.environ["ORCH_ID"],
    "goal": os.environ["ORCH_GOAL"],
    "status": "running",
    "round": 0,
    "agents": agents,
    "control": [],
    "started_at": os.environ["ORCH_NOW"],
    "updated_at": os.environ["ORCH_NOW"],
}
with open(os.environ["ORCH_RUN"], "w") as f:
    json.dump(run, f, indent=2)
    f.write("\n")
PY
  echo "orchestrate: initialised run $id ($RUN)"
}

# ── next ─────────────────────────────────────────────────
cmd_next() {
  _require_run
  local as_json="no"
  [ "${1:-}" = "--json" ] && as_json="yes"
  ORCH_RUN="$RUN" ORCH_JSON="$as_json" python3 <<'PY'
import json, os
run = json.load(open(os.environ["ORCH_RUN"]))
done = {a["id"] for a in run["agents"] if a["status"] == "done"}
ready = [a["id"] for a in run["agents"]
         if a["status"] == "pending" and all(d in done for d in a["deps"])]
if os.environ["ORCH_JSON"] == "yes":
    print(json.dumps(ready))
else:
    for rid in ready:
        print(rid)
PY
}

# ── mark ─────────────────────────────────────────────────
cmd_mark() {
  _require_run
  local id="${1:-}" status="${2:-}"; shift 2 || true
  local output=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --output) output="$2"; shift 2 ;;
      *) echo "orchestrate mark: unknown arg $1" >&2; exit 2 ;;
    esac
  done
  if [ -z "$id" ] || [ -z "$status" ]; then
    echo "orchestrate mark: usage: mark <id> <status> [--output <path>]" >&2
    exit 2
  fi
  case "$status" in
    pending|running|done|blocked) ;;
    *) echo "orchestrate mark: invalid status '$status'" >&2; exit 2 ;;
  esac
  ORCH_RUN="$RUN" ORCH_MARK_ID="$id" ORCH_MARK_STATUS="$status" \
  ORCH_MARK_OUTPUT="$output" ORCH_NOW="$(_now)" python3 <<'PY'
import json, os, sys
run = json.load(open(os.environ["ORCH_RUN"]))
mid = os.environ["ORCH_MARK_ID"]
status = os.environ["ORCH_MARK_STATUS"]
output = os.environ["ORCH_MARK_OUTPUT"]
now = os.environ["ORCH_NOW"]
found = False
for a in run["agents"]:
    if a["id"] != mid:
        continue
    found = True
    a["status"] = status
    if status == "running" and not a["started_at"]:
        a["started_at"] = now
    if status in ("done", "blocked"):
        a["finished_at"] = now
    if status == "pending":
        a["finished_at"] = None
    if output:
        a["output_ref"] = output
if not found:
    sys.stderr.write("orchestrate mark: no agent '%s'\n" % mid)
    sys.exit(1)
run["updated_at"] = now
json.dump(run, open(os.environ["ORCH_RUN"], "w"), indent=2)
open(os.environ["ORCH_RUN"], "a").write("\n")
PY
  echo "orchestrate: $id -> $status"
}

# ── intervene ────────────────────────────────────────────
cmd_intervene() {
  _require_run
  local action="" target="" note=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --action) action="$2"; shift 2 ;;
      --target) target="$2"; shift 2 ;;
      --note)   note="$2"; shift 2 ;;
      *) echo "orchestrate intervene: unknown arg $1" >&2; exit 2 ;;
    esac
  done
  if [ -z "$action" ]; then
    echo "orchestrate intervene: --action required" >&2; exit 2
  fi
  case "$action" in
    retry|block|add|edit|abort|note) ;;
    *) echo "orchestrate intervene: invalid action '$action'" >&2; exit 2 ;;
  esac
  ORCH_RUN="$RUN" ORCH_ACTION="$action" ORCH_TARGET="$target" \
  ORCH_NOTE="$note" ORCH_NOW="$(_now)" python3 <<'PY'
import json, os
run = json.load(open(os.environ["ORCH_RUN"]))
cid = "c%d" % (len(run["control"]) + 1)
run["control"].append({
    "id": cid,
    "at": os.environ["ORCH_NOW"],
    "action": os.environ["ORCH_ACTION"],
    "target": os.environ["ORCH_TARGET"] or None,
    "note": os.environ["ORCH_NOTE"] or None,
    "applied": False,
})
run["updated_at"] = os.environ["ORCH_NOW"]
json.dump(run, open(os.environ["ORCH_RUN"], "w"), indent=2)
open(os.environ["ORCH_RUN"], "a").write("\n")
print(cid)
PY
}

# ── apply-control ────────────────────────────────────────
cmd_apply_control() {
  _require_run
  ORCH_RUN="$RUN" ORCH_NOW="$(_now)" python3 <<'PY'
import json, os
run = json.load(open(os.environ["ORCH_RUN"]))
now = os.environ["ORCH_NOW"]
agents = {a["id"]: a for a in run["agents"]}
applied = []
for c in run["control"]:
    if c.get("applied"):
        continue
    action, target, note = c["action"], c.get("target"), c.get("note")
    if action == "retry" and target in agents:
        a = agents[target]
        a["status"] = "pending"; a["output_ref"] = None; a["finished_at"] = None
    elif action == "block" and target in agents:
        agents[target]["status"] = "blocked"; agents[target]["finished_at"] = now
    elif action == "edit" and target in agents and note:
        agents[target]["task"] = note
    elif action == "add" and target and target not in agents:
        run["agents"].append({
            "id": target, "task": note or "", "deps": [],
            "status": "pending", "output_ref": None,
            "started_at": None, "finished_at": None,
        })
    elif action == "abort":
        run["status"] = "aborted"
    # 'note' actions relay via messages.jsonl, no state change here.
    c["applied"] = True
    applied.append(c["id"])
run["updated_at"] = now
json.dump(run, open(os.environ["ORCH_RUN"], "w"), indent=2)
open(os.environ["ORCH_RUN"], "a").write("\n")
print("applied: %s" % (", ".join(applied) if applied else "(none)"))
PY
}

# ── message / relay ──────────────────────────────────────
cmd_message() {
  local from="" to="" text=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --from) from="$2"; shift 2 ;;
      --to)   to="$2"; shift 2 ;;
      --text) text="$2"; shift 2 ;;
      *) echo "orchestrate message: unknown arg $1" >&2; exit 2 ;;
    esac
  done
  if [ -z "$from" ] || [ -z "$to" ] || [ -z "$text" ]; then
    echo "orchestrate message: --from, --to, --text all required" >&2; exit 2
  fi
  mkdir -p "$ORCH_DIR"
  local round=0
  [ -f "$RUN" ] && round="$(ORCH_RUN="$RUN" python3 -c 'import json,os;print(json.load(open(os.environ["ORCH_RUN"]))["round"])')"
  ORCH_FROM="$from" ORCH_TO="$to" ORCH_TEXT="$text" ORCH_ROUND="$round" \
  ORCH_NOW="$(_now)" python3 <<'PY' >>"$MSG"
import json, os
print(json.dumps({
    "at": os.environ["ORCH_NOW"],
    "from": os.environ["ORCH_FROM"],
    "to": os.environ["ORCH_TO"],
    "round": int(os.environ["ORCH_ROUND"]),
    "text": os.environ["ORCH_TEXT"],
}))
PY
  echo "orchestrate: message $from -> $to"
}

cmd_relay() {
  local to=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --to) to="$2"; shift 2 ;;
      *) echo "orchestrate relay: unknown arg $1" >&2; exit 2 ;;
    esac
  done
  [ -n "$to" ] || { echo "orchestrate relay: --to required" >&2; exit 2; }
  [ -f "$MSG" ] || return 0
  ORCH_MSG="$MSG" ORCH_TO="$to" python3 <<'PY'
import json, os
to = os.environ["ORCH_TO"]
for line in open(os.environ["ORCH_MSG"]):
    line = line.strip()
    if not line:
        continue
    m = json.loads(line)
    if m["from"] == to:
        continue
    if m["to"] == to or m["to"] == "all":
        print("[r%s] %s -> %s: %s" % (m["round"], m["from"], m["to"], m["text"]))
PY
}

# ── advance-round ────────────────────────────────────────
cmd_advance_round() {
  _require_run
  ORCH_RUN="$RUN" ORCH_NOW="$(_now)" python3 <<'PY'
import json, os
run = json.load(open(os.environ["ORCH_RUN"]))
run["round"] += 1
run["updated_at"] = os.environ["ORCH_NOW"]
json.dump(run, open(os.environ["ORCH_RUN"], "w"), indent=2)
open(os.environ["ORCH_RUN"], "a").write("\n")
print(run["round"])
PY
}

# ── state ────────────────────────────────────────────────
# Computes the overall run status and syncs it into run.json.
#   aborted  — left as-is (terminal, set by an abort intervention)
#   done     — every agent is done
#   paused   — agents remain but none are ready and none are running (deadlock)
#   running  — otherwise
cmd_state() {
  _require_run
  ORCH_RUN="$RUN" ORCH_NOW="$(_now)" python3 <<'PY'
import json, os
run = json.load(open(os.environ["ORCH_RUN"]))
agents = run["agents"]
if run["status"] == "aborted":
    print("aborted"); raise SystemExit
done = {a["id"] for a in agents if a["status"] == "done"}
running = [a for a in agents if a["status"] == "running"]
pending = [a for a in agents if a["status"] == "pending"]
ready = [a for a in pending if all(d in done for d in a["deps"])]
if agents and all(a["status"] == "done" for a in agents):
    state = "done"
elif not ready and not running:
    # Nothing runnable and nothing in flight, yet not all done → a blocked
    # or dependency-deadlocked agent remains. Pause for a human decision.
    state = "paused"
else:
    state = "running"
if state in ("done", "paused"):
    run["status"] = state
    run["updated_at"] = os.environ["ORCH_NOW"]
    json.dump(run, open(os.environ["ORCH_RUN"], "w"), indent=2)
    open(os.environ["ORCH_RUN"], "a").write("\n")
print(state)
PY
}

# ── status (dashboard) ───────────────────────────────────
cmd_status() {
  _require_run
  ORCH_RUN="$RUN" python3 <<'PY'
import json, os
run = json.load(open(os.environ["ORCH_RUN"]))
glyph = {"pending": "○", "running": "◐", "done": "●", "blocked": "✗"}
print("Orchestration run %s" % run["id"])
print("Goal:   %s" % (run["goal"] or "(none)"))
print("Status: %s   Round: %s" % (run["status"], run["round"]))
print("")
print("Agents:")
done = {a["id"] for a in run["agents"] if a["status"] == "done"}
for a in run["agents"]:
    deps = ",".join(a["deps"]) if a["deps"] else "-"
    blocked_by = [d for d in a["deps"] if d not in done]
    ready = a["status"] == "pending" and not blocked_by
    tag = " READY" if ready else ""
    print("  %s %-6s %-8s deps:%-12s %s%s" % (
        glyph.get(a["status"], "?"), a["id"], a["status"], deps, a["task"][:40], tag))
pending_ctl = [c for c in run["control"] if not c.get("applied")]
print("")
if pending_ctl:
    print("Pending interventions:")
    for c in pending_ctl:
        print("  %s %s target=%s note=%s" % (c["id"], c["action"], c.get("target"), c.get("note")))
else:
    print("Pending interventions: (none)")
stuck = [a["id"] for a in run["agents"] if a["status"] == "blocked"]
if stuck:
    print("Blocked agents: %s" % ", ".join(stuck))
PY
}

# ── dispatch ─────────────────────────────────────────────
main() {
  local cmd="${1:-}"; shift || true
  case "$cmd" in
    init)          cmd_init "$@" ;;
    next)          cmd_next "$@" ;;
    mark)          cmd_mark "$@" ;;
    intervene)     cmd_intervene "$@" ;;
    apply-control) cmd_apply_control "$@" ;;
    message)       cmd_message "$@" ;;
    relay)         cmd_relay "$@" ;;
    advance-round) cmd_advance_round "$@" ;;
    state)         cmd_state "$@" ;;
    status)        cmd_status "$@" ;;
    ""|-h|--help)
      grep '^#' "$0" | sed 's/^# \{0,1\}//' | head -n 22 ;;
    *)
      echo "orchestrate: unknown command '$cmd' (see --help)" >&2; exit 2 ;;
  esac
}

main "$@"
