#!/usr/bin/env bash
# test-guard-rules.sh — Tests for guard-rules.yaml external config support
# Exercises hooks/pre-dangerous-cmd.sh: hardcoded rules + YAML rules
# (global ~/.claude-harness/guard-rules.yaml, project-local .harness-guard-rules.yaml).
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
HOOK="${SCRIPT_DIR}/../hooks/pre-dangerous-cmd.sh"
PASS=0; FAIL=0; TOTAL=0

setup() {
  TEST_HOME=$(mktemp -d)
  mkdir -p "${TEST_HOME}/.claude-harness"
  # Scope gate: current dir is in scope
  echo "SCOPE_PARENTS=(\"$(pwd)\")" > "${TEST_HOME}/.claude-harness/config"
}

cleanup() {
  rm -rf "$TEST_HOME"
}

assert_deny() {
  local label="$1" input="$2"
  TOTAL=$((TOTAL + 1))
  OUT=$(echo "$input" | HOME="$TEST_HOME" bash "$HOOK" 2>/dev/null)
  if echo "$OUT" | jq -e '.hookSpecificOutput.permissionDecision == "deny"' >/dev/null 2>&1; then
    PASS=$((PASS + 1)); echo "  PASS: $label"
  else
    FAIL=$((FAIL + 1)); echo "  FAIL: $label (expected deny, got: $OUT)"
  fi
}

assert_warn() {
  local label="$1" input="$2" msg_pattern="$3"
  TOTAL=$((TOTAL + 1))
  OUT=$(echo "$input" | HOME="$TEST_HOME" bash "$HOOK" 2>/dev/null)
  # warned: no deny decision, but message printed to stderr or stdout
  HAS_DENY=$(echo "$OUT" | jq -e '.hookSpecificOutput.permissionDecision == "deny"' >/dev/null 2>&1 && echo yes || echo no)
  if [ "$HAS_DENY" = "no" ] && echo "$OUT" | grep -qiE "$msg_pattern"; then
    PASS=$((PASS + 1)); echo "  PASS: $label"
  else
    FAIL=$((FAIL + 1)); echo "  FAIL: $label (deny=$HAS_DENY, out=$OUT)"
  fi
}

assert_allow() {
  local label="$1" input="$2"
  TOTAL=$((TOTAL + 1))
  OUT=$(echo "$input" | HOME="$TEST_HOME" bash "$HOOK" 2>/dev/null)
  if echo "$OUT" | jq -e '.hookSpecificOutput.permissionDecision == "deny"' >/dev/null 2>&1; then
    FAIL=$((FAIL + 1)); echo "  FAIL: $label (unexpectedly denied)"
  else
    PASS=$((PASS + 1)); echo "  PASS: $label"
  fi
}

mk_input() {
  local cmd="$1"
  jq -n --arg cmd "$cmd" '{"tool_name":"Bash","tool_input":{"command":$cmd}}'
}

setup
trap cleanup EXIT

# --- AC1.1: guard-rules.yaml loaded and blocks custom rule ---
echo "=== Test: AC1.1 — custom blocked rule from ~/.claude-harness/guard-rules.yaml ==="
cat > "${TEST_HOME}/.claude-harness/guard-rules.yaml" <<'YAML'
blocked:
  - id: custom_block
    pattern: 'DELETE FROM.*custom'
    message: "Custom block: delete custom rows"
warned: []
YAML
assert_deny "custom blocked rule fires" "$(mk_input 'psql -c "DELETE FROM custom_data WHERE 1=1"')"

# --- AC1.2: no guard-rules.yaml → falls back to hardcoded rules ---
echo "=== Test: AC1.2 — fallback to hardcoded rules when yaml missing ==="
rm -f "${TEST_HOME}/.claude-harness/guard-rules.yaml"
assert_deny "hardcoded rm -rf / still blocked" "$(mk_input 'rm -rf /')"
assert_deny "hardcoded --no-verify still blocked" "$(mk_input 'git commit --no-verify -m "msg"')"

# --- AC1.3: project-local .harness-guard-rules.yaml merges and local wins ---
echo "=== Test: AC1.3 — local .harness-guard-rules.yaml merges alongside global ==="
cat > "${TEST_HOME}/.claude-harness/guard-rules.yaml" <<'YAML'
blocked:
  - id: global_rule
    pattern: 'DELETE FROM global_table'
    message: "Global block"
warned: []
YAML
cat > ".harness-guard-rules.yaml" <<'YAML'
blocked:
  - id: local_rule
    pattern: 'DELETE FROM local_table'
    message: "Local block"
warned: []
YAML
assert_deny "local rule fires" "$(mk_input 'DELETE FROM local_table WHERE 1=1')"
assert_deny "global rule still fires" "$(mk_input 'DELETE FROM global_table WHERE 1=1')"
rm -f ".harness-guard-rules.yaml"

# --- AC1.4: parsing via python yaml (no yq dependency) ---
echo "=== Test: AC1.4 — yaml parsed correctly without yq ==="
cat > "${TEST_HOME}/.claude-harness/guard-rules.yaml" <<'YAML'
blocked:
  - id: no_yq_test
    pattern: 'DANGEROUS_CMD_NO_YQ'
    message: "Block from yaml without yq"
warned: []
YAML
assert_deny "yaml parsed without yq" "$(mk_input 'DANGEROUS_CMD_NO_YQ --force')"

# --- AC1.5: warned rules output message but do NOT deny ---
echo "=== Test: AC1.5 — warned rules warn only, no deny ==="
cat > "${TEST_HOME}/.claude-harness/guard-rules.yaml" <<'YAML'
blocked: []
warned:
  - id: warn_test
    pattern: 'risky_operation'
    message: "Warning: risky operation detected"
YAML
assert_warn "warned rule prints message" "$(mk_input 'risky_operation --dry-run')" "Warning|risky"
assert_allow "warned rule does not deny" "$(mk_input 'risky_operation --dry-run')"

# --- Hardcoded rules still work alongside yaml rules ---
echo "=== Test: hardcoded rules coexist with yaml rules ==="
cat > "${TEST_HOME}/.claude-harness/guard-rules.yaml" <<'YAML'
blocked:
  - id: yaml_extra
    pattern: 'extra_blocked_cmd'
    message: "Extra block"
warned: []
YAML
assert_deny "hardcoded rm -rf / still blocked with yaml present" "$(mk_input 'rm -rf /')"
assert_deny "yaml extra rule blocked" "$(mk_input 'extra_blocked_cmd --all')"

# --- AND logic: pattern as a list requires ALL sub-patterns to match ---
echo "=== Test: AND-pattern (pattern list, both conditions required) ==="
cat > "${TEST_HOME}/.claude-harness/guard-rules.yaml" <<'YAML'
blocked:
  - id: force_push_protected
    pattern:
      - 'git\s+push\s+.*(-f\b|--force\b)'
      - '(main|master|develop)'
    message: "Blocking force push to protected branch"
warned: []
YAML
# Must block: force + protected branch (also caught by hardcoded rule; either way → deny)
assert_deny "force push to main is denied" \
  "$(mk_input 'git push -f origin main')"
assert_deny "force push to develop is denied" \
  "$(mk_input 'git push --force origin develop')"
# Must allow: force push to feature branch (no protected branch match)
assert_allow "force push to feature branch is allowed" \
  "$(mk_input 'git push -f origin feature/my-fix')"
# Must allow: normal push to protected branch (no -f flag)
assert_allow "normal push to main without -f is allowed" \
  "$(mk_input 'git push origin main')"

# --- no_verify in commit message must NOT false-positive ---
echo "=== Test: --no-verify in commit message text is not a false positive ==="
rm -f "${TEST_HOME}/.claude-harness/guard-rules.yaml"
# Hardcoded bash rule strips -m content before checking → should allow
assert_allow "commit message containing --no-verify text is allowed" \
  "$(mk_input 'git commit -m "do not use --no-verify in hooks"')"
# Real --no-verify flag still blocked by hardcoded bash rule
assert_deny "real --no-verify flag is still blocked" \
  "$(mk_input 'git commit --no-verify -m "wip"')"

echo ""
echo "=== Results ==="
echo "Total: $TOTAL  Pass: $PASS  Fail: $FAIL"
[ "$FAIL" -eq 0 ] && { echo "ALL TESTS PASSED"; exit 0; } || exit 1
