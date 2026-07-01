#!/usr/bin/env bash
# pre-dangerous-cmd.sh — Dangerous command blocker (PreToolUse: Bash)
# Hard-blocks destructive commands via JSON deny, even in bypassPermissions mode.
# Extra project rules can be added via ~/.claude-harness/guard-rules.yaml
# (global) or .harness-guard-rules.yaml (project-local; same id → local wins).

# Scope gate (strict opt-in via ~/.claude-harness/config or ~/.claude-harness/projects)
SCOPE_LIB="$(dirname "$0")/_scope.sh"
if [ -f "$SCOPE_LIB" ]; then
  # shellcheck disable=SC1090
  . "$SCOPE_LIB" && harness_in_scope || exit 0
fi

INPUT=$(cat)
CMD=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)

[ -z "$CMD" ] && exit 0

BLOCKED=""
REASON=""

# 1. Root/home/cwd deletion (safe paths like /tmp/file are allowed)
if echo "$CMD" | grep -qE 'rm\s+(-[a-zA-Z]+\s+|--[a-z-]+\s+)*(\/(\s|$)|~\/?(\s|$)|\./(\s|$)|\.\s)'; then
  BLOCKED="yes"
  REASON="Blocking catastrophic path deletion (rm -rf / | ~ | .)"
fi

# 2. Force push to protected branches
if echo "$CMD" | grep -qE 'git\s+push\s+.*(-f|--force)' && echo "$CMD" | grep -qE '(main|master|develop)'; then
  BLOCKED="yes"
  REASON="Blocking force push to protected branch (main/master/develop)"
fi

# 3. git reset --hard on protected branches
if echo "$CMD" | grep -qE 'git\s+reset\s+--hard'; then
  CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
  if echo "$CURRENT_BRANCH" | grep -qE '^(main|master|develop)$'; then
    BLOCKED="yes"
    REASON="Blocking git reset --hard on protected branch (${CURRENT_BRANCH})"
  fi
fi

# 4. --no-verify bypass; strip -m/--message to avoid false positives in commit message text
GIT_EXEC_LINES=$(echo "$CMD" | grep -E '(^|[;&|]\s*)git\s+(commit|push)\b' || true)
GIT_FLAGS_ONLY=$(echo "$GIT_EXEC_LINES" | sed 's/ -m .*//; s/ --message .*//' || true)
if [ -n "$GIT_FLAGS_ONLY" ] && echo "$GIT_FLAGS_ONLY" | grep -qE '(--no-verify|--no-gpg-sign)'; then
  BLOCKED="yes"
  REASON="Blocking --no-verify bypass — pre-commit hooks must run."
fi

# 5. Destructive SQL
if echo "$CMD" | grep -qiE '(DROP\s+(TABLE|DATABASE|COLUMN)|TRUNCATE\s+TABLE)'; then
  BLOCKED="yes"
  REASON="Blocking destructive SQL (DROP/TRUNCATE). Review with /harness/review --db first."
fi

# 6. chmod 777 — least privilege violation
if echo "$CMD" | grep -qE 'chmod\s+777'; then
  BLOCKED="yes"
  REASON="Blocking chmod 777 — set minimum required permissions."
fi

# --- YAML rule check (runs only when hardcoded rules did not already block) ---
if [ -z "$BLOCKED" ]; then
  GLOBAL_YAML="${HOME}/.claude-harness/guard-rules.yaml"
  LOCAL_YAML=".harness-guard-rules.yaml"

  YAML_RESULT=$(GUARD_CMD="$CMD" \
    GUARD_GLOBAL="$GLOBAL_YAML" \
    GUARD_LOCAL="$LOCAL_YAML" \
    python3 <<'PYEOF'
import sys, os, re, json
try:
    import yaml
except ImportError:
    sys.exit(0)

def load(path):
    try:
        with open(path) as f:
            return yaml.safe_load(f) or {}
    except Exception:
        return {}

global_r = load(os.environ.get('GUARD_GLOBAL', ''))
local_r  = load(os.environ.get('GUARD_LOCAL',  ''))

def merge(key):
    gmap = {(r.get('id') or str(i)): r for i, r in enumerate(global_r.get(key) or [])}
    lmap = {(r.get('id') or str(i)): r for i, r in enumerate(local_r.get(key)  or [])}
    gmap.update(lmap)
    return list(gmap.values())

cmd = os.environ.get('GUARD_CMD', '')

def matches(r, cmd):
    """Return True if rule matches cmd. pattern may be a string or list (AND logic)."""
    pat = r.get('pattern', '')
    try:
        if isinstance(pat, list):
            return all(re.search(p, cmd) for p in pat)
        return bool(re.search(pat, cmd))
    except Exception:
        return False

for r in merge('blocked'):
    if matches(r, cmd):
        print(json.dumps({'type': 'blocked', 'message': r.get('message', 'Blocked by guard rule')}))
        sys.exit(0)

for r in merge('warned'):
    if matches(r, cmd):
        print(json.dumps({'type': 'warned', 'message': r.get('message', 'Warning: guard rule matched')}))
        sys.exit(0)
PYEOF
  )

  if [ -n "$YAML_RESULT" ]; then
    YAML_TYPE=$(echo "$YAML_RESULT" | jq -r '.type' 2>/dev/null)
    YAML_MSG=$(echo "$YAML_RESULT" | jq -r '.message' 2>/dev/null)
    if [ "$YAML_TYPE" = "blocked" ]; then
      BLOCKED="yes"
      REASON="$YAML_MSG"
    elif [ "$YAML_TYPE" = "warned" ]; then
      echo "⚠️ [harness guard] ${YAML_MSG}"
    fi
  fi
fi

if [ -n "$BLOCKED" ]; then
  jq -n --arg reason "⛔ [harness guard] ${REASON}" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'
fi

exit 0
