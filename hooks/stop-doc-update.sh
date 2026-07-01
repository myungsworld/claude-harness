#!/usr/bin/env bash
# stop-doc-update.sh — Auto doc update prompt (Stop hook)
# Detects changed files and instructs Claude to update ARCHITECTURE.md / DECISION.md.
# stdout is delivered to Claude as follow-up instructions.

# Scope gate (strict opt-in via ~/.claude-harness/config or ~/.claude-harness/projects)
SCOPE_LIB="$(dirname "$0")/_scope.sh"
if [ -f "$SCOPE_LIB" ]; then
  # shellcheck disable=SC1090
  . "$SCOPE_LIB" && harness_in_scope || exit 0
fi

# Collect all changed files: staged, unstaged, last commit
CHANGED=$(git diff --name-only HEAD 2>/dev/null)
STAGED=$(git diff --cached --name-only 2>/dev/null)
RECENT_COMMIT=$(git diff --name-only HEAD~1..HEAD 2>/dev/null || true)
ALL_CHANGED=$(printf '%s\n%s\n%s' "$CHANGED" "$STAGED" "$RECENT_COMMIT" | sort -u | grep -v '^$')

[ -z "$ALL_CHANGED" ] && exit 0

ACTIONS=""

# ─── 1. ARCHITECTURE.md ──────────────────────────────────────────
ARCH_HITS=$(echo "$ALL_CHANGED" | grep -cE '(Dockerfile|docker-compose|\.tf$|internal/.*/(handler|router|route)|src/(api|routes)|cmd/|migrations/|\.proto$|go\.sum|package-lock\.json|Cargo\.lock)' || true)
if [ "$ARCH_HITS" -gt 0 ]; then
  if ! echo "$ALL_CHANGED" | grep -q 'ARCHITECTURE.md'; then
    ARCH_FILES=$(echo "$ALL_CHANGED" | grep -E '(Dockerfile|docker-compose|\.tf$|internal/.*/(handler|router|route)|src/(api|routes)|cmd/|migrations/|\.proto$)' | head -5)
    ACTIONS="${ACTIONS}\n📐 [SUGGESTION] Consider updating ARCHITECTURE.md"
    ACTIONS="${ACTIONS}\n   ${ARCH_HITS} architecture-impacting file(s) changed:"
    while IFS= read -r f; do
      [ -n "$f" ] && ACTIONS="${ACTIONS}\n   - $f"
    done <<< "$ARCH_FILES"
    ACTIONS="${ACTIONS}\n"
    ACTIONS="${ACTIONS}\n   → Read ARCHITECTURE.md, update component diagram/layers/data flow/deps/history to reflect these changes."
    ACTIONS="${ACTIONS}\n     Show diff to user, get confirmation, then apply."
  fi
fi

# ─── 2. DECISION.md ADR ────────────────────────────────────────────
DEP_CHANGES=$(echo "$ALL_CHANGED" | grep -E '(go\.mod|package\.json|Cargo\.toml|pyproject\.toml|requirements\.txt)' || true)
NEW_DIRS=$(echo "$ALL_CHANGED" | grep -E '(internal/[^/]+/|src/[^/]+/|pkg/[^/]+/)' | sed 's|/[^/]*$||' | sort -u || true)
MIGRATION_CHANGES=$(echo "$ALL_CHANGED" | grep -E 'migrations/' || true)
CONFIG_CHANGES=$(echo "$ALL_CHANGED" | grep -E '(\.env\.example|docker-compose|Dockerfile|\.tf$|lefthook\.yml|\.golangci)' || true)

DECISION_TRIGGERS=""
[ -n "$DEP_CHANGES" ] && DECISION_TRIGGERS="${DECISION_TRIGGERS}dependency changes, "
[ -n "$NEW_DIRS" ] && DECISION_TRIGGERS="${DECISION_TRIGGERS}new module/package, "
[ -n "$MIGRATION_CHANGES" ] && DECISION_TRIGGERS="${DECISION_TRIGGERS}DB schema change, "
[ -n "$CONFIG_CHANGES" ] && DECISION_TRIGGERS="${DECISION_TRIGGERS}infrastructure/config change, "

if [ -n "$DECISION_TRIGGERS" ]; then
  if ! echo "$ALL_CHANGED" | grep -q 'DECISION.md'; then
    DECISION_TRIGGERS="${DECISION_TRIGGERS%, }"  # trim trailing comma
    ACTIONS="${ACTIONS}\n"
    ACTIONS="${ACTIONS}\n📋 [SUGGESTION] Consider adding an ADR to DECISION.md"
    ACTIONS="${ACTIONS}\n   Triggers: ${DECISION_TRIGGERS}"
    [ -n "$DEP_CHANGES" ] && ACTIONS="${ACTIONS}\n   Changed dependency files: $(echo "$DEP_CHANGES" | tr '\n' ', ' | sed 's/,$//')"
    [ -n "$NEW_DIRS" ] && ACTIONS="${ACTIONS}\n   New directories: $(echo "$NEW_DIRS" | tr '\n' ', ' | sed 's/,$//')"
    ACTIONS="${ACTIONS}\n"
    ACTIONS="${ACTIONS}\n   → Write an ADR to DECISION.md from conversation context:"
    ACTIONS="${ACTIONS}\n     - Context / Alternatives / Decision / Outcome"
    ACTIONS="${ACTIONS}\n     Use next DEC-NNN number. Show to user, confirm, then append."
  fi
fi

if [ -n "$ACTIONS" ]; then
  echo ""
  echo "📌 [harness] Task complete — doc updates may be needed:"
  echo -e "$ACTIONS"
  echo ""
fi

exit 0
