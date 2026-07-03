#!/usr/bin/env bash
# test-orchestrate.sh — Tests for the orchestration engine core (scripts/orchestrate.sh).
# Exercises the deterministic state machine: init → dependency-gated next →
# mark → intervene/apply-control → message/relay → state transitions.
# No LLM involved; a temp HARNESS_DIR isolates all state.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ORCH="${SCRIPT_DIR}/../scripts/orchestrate.sh"
PASS=0; FAIL=0; TOTAL=0

setup() {
  TEST_HOME=$(mktemp -d)
  export HARNESS_DIR="${TEST_HOME}/.claude-harness"
  cat > "${TEST_HOME}/plan.json" <<'JSON'
[
  {"id":"a1","task":"design schema","deps":[]},
  {"id":"a2","task":"backend","deps":["a1"]},
  {"id":"a3","task":"frontend","deps":["a1"]}
]
JSON
}

cleanup() { rm -rf "$TEST_HOME"; }

# assert_eq <label> <expected> <actual>
assert_eq() {
  local label="$1" expected="$2" actual="$3"
  TOTAL=$((TOTAL + 1))
  if [ "$expected" = "$actual" ]; then
    PASS=$((PASS + 1)); echo "  PASS: $label"
  else
    FAIL=$((FAIL + 1)); echo "  FAIL: $label (expected [$expected], got [$actual])"
  fi
}

# assert_contains <label> <needle> <haystack>
assert_contains() {
  local label="$1" needle="$2" haystack="$3"
  TOTAL=$((TOTAL + 1))
  if echo "$haystack" | grep -qF "$needle"; then
    PASS=$((PASS + 1)); echo "  PASS: $label"
  else
    FAIL=$((FAIL + 1)); echo "  FAIL: $label (missing [$needle] in: $haystack)"
  fi
}

# Sort helper so ready-set order is stable for comparison.
sorted() { printf '%s\n' "$@" | tr ' ' '\n' | sort | paste -sd' ' -; }

setup
trap cleanup EXIT

echo "=== AC1: init creates run.json with all agents pending ==="
bash "$ORCH" init --goal "demo" --plan "${TEST_HOME}/plan.json" --id run1 >/dev/null
assert_eq "run.json exists" "yes" "$([ -f "${HARNESS_DIR}/orchestrator/run.json" ] && echo yes || echo no)"
STATE=$(bash "$ORCH" state)
assert_eq "fresh run is running" "running" "$STATE"

echo "=== AC2: next respects dependencies (only a1 ready) ==="
READY=$(bash "$ORCH" next | tr '\n' ' ' | sed 's/ $//')
assert_eq "only a1 ready initially" "a1" "$READY"

echo "=== AC3: marking a1 done unblocks its dependents ==="
bash "$ORCH" mark a1 running >/dev/null
bash "$ORCH" mark a1 done >/dev/null
READY=$(bash "$ORCH" next | tr '\n' ' ' | sed 's/ $//')
assert_eq "a2 and a3 ready after a1 done" "a2 a3" "$(sorted "$READY")"

echo "=== AC4: mark sets output_ref and timestamps ==="
bash "$ORCH" mark a2 done --output "/tmp/a2.md" >/dev/null
OUT_REF=$(HARNESS_DIR="$HARNESS_DIR" python3 -c 'import json,os;print(next(a["output_ref"] for a in json.load(open(os.environ["HARNESS_DIR"]+"/orchestrator/run.json"))["agents"] if a["id"]=="a2"))')
assert_eq "a2 output_ref recorded" "/tmp/a2.md" "$OUT_REF"

echo "=== AC5: intervene queues a control directive, apply-control drains it ==="
CID=$(bash "$ORCH" intervene --action retry --target a2)
assert_eq "control id returned" "c1" "$CID"
APPLIED=$(bash "$ORCH" apply-control)
assert_contains "apply-control reports c1" "c1" "$APPLIED"
READY=$(bash "$ORCH" next | tr '\n' ' ' | sed 's/ $//')
assert_eq "retry reset a2 to pending" "a2 a3" "$(sorted "$READY")"

echo "=== AC6: block intervention marks an agent blocked ==="
bash "$ORCH" intervene --action block --target a3 >/dev/null
bash "$ORCH" apply-control >/dev/null
READY=$(bash "$ORCH" next | tr '\n' ' ' | sed 's/ $//')
assert_eq "a3 no longer ready after block" "a2" "$READY"

echo "=== AC7: messages relay to the right recipient ==="
bash "$ORCH" message --from a1 --to a2 --text "use snake_case" >/dev/null
bash "$ORCH" message --from a1 --to all --text "keep it small" >/dev/null
bash "$ORCH" message --from a2 --to a2 --text "self note ignored" >/dev/null
RELAY=$(bash "$ORCH" relay --to a2)
assert_contains "direct message delivered" "use snake_case" "$RELAY"
assert_contains "broadcast delivered" "keep it small" "$RELAY"
assert_eq "self-message filtered out" "no" "$(echo "$RELAY" | grep -qF "self note" && echo yes || echo no)"

echo "=== AC8: state reaches done when all agents terminal (done/blocked) ==="
bash "$ORCH" mark a2 done >/dev/null
# a3 is blocked, a1/a2 done → no pending, none running, but not all done.
# Terminal-but-not-all-done with nothing runnable → paused (deadlock guard).
STATE=$(bash "$ORCH" state)
assert_eq "blocked leftover yields paused" "paused" "$STATE"

echo "=== AC9: abort intervention makes the run terminal ==="
bash "$ORCH" intervene --action abort >/dev/null
bash "$ORCH" apply-control >/dev/null
STATE=$(bash "$ORCH" state)
assert_eq "aborted run stays aborted" "aborted" "$STATE"

echo "=== AC10: all-done path reports done ==="
bash "$ORCH" init --goal "demo2" --plan "${TEST_HOME}/plan.json" --id run2 >/dev/null
bash "$ORCH" mark a1 done >/dev/null
bash "$ORCH" mark a2 done >/dev/null
bash "$ORCH" mark a3 done >/dev/null
STATE=$(bash "$ORCH" state)
assert_eq "all agents done yields done" "done" "$STATE"

echo ""
echo "=== Results ==="
echo "Total: $TOTAL  Pass: $PASS  Fail: $FAIL"
[ "$FAIL" -eq 0 ] && { echo "ALL TESTS PASSED"; exit 0; } || exit 1
