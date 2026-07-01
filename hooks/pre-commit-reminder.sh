#!/usr/bin/env bash
# pre-commit-reminder.sh — Doc update reminder (PreToolUse: git commit)
# Checks staged files for changes that may require ARCHITECTURE/DECISION/AGENTS.md updates.
# Informational only — does not block.

# Scope gate (strict opt-in via ~/.claude-harness/config or ~/.claude-harness/projects)
SCOPE_LIB="$(dirname "$0")/_scope.sh"
if [ -f "$SCOPE_LIB" ]; then
  # shellcheck disable=SC1090
  . "$SCOPE_LIB" && harness_in_scope || exit 0
fi

STAGED=$(git diff --cached --name-only 2>/dev/null)
[ -z "$STAGED" ] && exit 0

REMINDERS=""

# 1. ARCHITECTURE.md trigger?
ARCH_TRIGGERS=$(echo "$STAGED" | grep -E '(Dockerfile|docker-compose|\.tf$|internal/.*/(handler|router|route)|src/(api|routes)|cmd/|migrations/|\.proto$)' || true)
if [ -n "$ARCH_TRIGGERS" ]; then
  REMINDERS="${REMINDERS}\n📐 ARCHITECTURE.md — impacted files:"
  while IFS= read -r f; do
    REMINDERS="${REMINDERS}\n   $f"
  done <<< "$(echo "$ARCH_TRIGGERS" | head -5)"
fi

# 2. DECISION.md trigger?
DECISION_TRIGGERS=$(echo "$STAGED" | grep -E '(go\.mod|package\.json|Cargo\.toml|pyproject\.toml|requirements\.txt|migrations/)' || true)
if [ -n "$DECISION_TRIGGERS" ]; then
  REMINDERS="${REMINDERS}\n📋 DECISION.md — dep/schema change (ADR needed?):"
  while IFS= read -r f; do
    REMINDERS="${REMINDERS}\n   $f"
  done <<< "$(echo "$DECISION_TRIGGERS" | head -5)"
fi

# 3. AGENTS.md trigger?
AGENTS_TRIGGERS=$(echo "$STAGED" | grep -E '(Makefile|package\.json|lefthook\.yml|\.golangci\.|\.eslintrc|pyproject\.toml|Cargo\.toml)' || true)
if [ -n "$AGENTS_TRIGGERS" ]; then
  REMINDERS="${REMINDERS}\n📝 AGENTS.md — build/lint config changed (Commands section needs update?):"
  while IFS= read -r f; do
    REMINDERS="${REMINDERS}\n   $f"
  done <<< "$(echo "$AGENTS_TRIGGERS" | head -5)"
fi

if [ -n "$REMINDERS" ]; then
  echo ""
  echo "📌 [harness] Docs may need updating:"
  echo -e "$REMINDERS"
  echo ""
  echo "If no update needed, proceed with the commit."
fi

exit 0
