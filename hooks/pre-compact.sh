#!/usr/bin/env bash
# pre-compact.sh — Snapshot working state before context compaction (PreCompact)
# Saves PII-free metadata to .claude/state/harness-snapshot.json so session-start.sh
# can resume after compaction. Never stores file contents or conversation text.
set -euo pipefail

# Scope gate (strict opt-in via ~/.claude-harness/config or ~/.claude-harness/projects)
SCOPE_LIB="$(dirname "$0")/_scope.sh"
if [ -f "$SCOPE_LIB" ]; then
  # shellcheck disable=SC1090
  . "$SCOPE_LIB" && harness_in_scope || exit 0
fi

STATE_DIR=".claude/state"
SNAPSHOT="${STATE_DIR}/harness-snapshot.json"

# Only snapshot inside a git repo
if ! git rev-parse --show-toplevel >/dev/null 2>&1; then
  exit 0
fi

mkdir -p "$STATE_DIR"

BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
LAST_COMMIT=$(git log --oneline -1 2>/dev/null || echo "")
DIRTY_COUNT=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
# Top-10 changed files (paths only, no contents)
CHANGED=$(git status --porcelain 2>/dev/null | awk '{print $2}' | head -10 | jq -R . | jq -s .)
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

# Recent TODO/FIXME markers touched in working tree (grep modified files only)
TODOS="[]"
if [ "$DIRTY_COUNT" -gt 0 ] && command -v jq >/dev/null 2>&1; then
  TODOS=$(git status --porcelain 2>/dev/null | awk '{print $2}' \
    | xargs -I{} grep -Hn -E "TODO|FIXME|XXX" {} 2>/dev/null \
    | head -5 | jq -R . | jq -s . 2>/dev/null || echo "[]")
fi

jq -n \
  --arg ts "$TIMESTAMP" \
  --arg branch "$BRANCH" \
  --arg commit "$LAST_COMMIT" \
  --argjson dirty "$DIRTY_COUNT" \
  --argjson changed "$CHANGED" \
  --argjson todos "$TODOS" \
  '{
    timestamp: $ts,
    branch: $branch,
    last_commit: $commit,
    dirty_count: $dirty,
    changed_files: $changed,
    active_todos: $todos
  }' > "$SNAPSHOT" 2>/dev/null || true

# PreCompact output is shown to the user
echo "📸 [harness] Snapshot saved: ${SNAPSHOT}"
exit 0
