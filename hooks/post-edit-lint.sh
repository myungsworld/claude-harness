#!/usr/bin/env bash
# post-edit-lint.sh — Fast per-file lint/format hint (PostToolUse: Write|Edit)
# Async, best-effort. Hard cap: 2s per file. Never blocks — hints only.
# Shortens the feedback loop vs waiting for the pre-commit lefthook.
set -uo pipefail

# Scope gate (strict opt-in via ~/.claude-harness/config or ~/.claude-harness/projects)
SCOPE_LIB="$(dirname "$0")/_scope.sh"
if [ -f "$SCOPE_LIB" ]; then
  # shellcheck disable=SC1090
  . "$SCOPE_LIB" && harness_in_scope || exit 0
fi

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // .tool_input.filePath // empty' 2>/dev/null)

[ -z "$FILE_PATH" ] && exit 0
[ ! -f "$FILE_PATH" ] && exit 0

EXT="${FILE_PATH##*.}"
ISSUES=""

run_with_timeout() {
  # portable timeout: uses perl alarm (macOS lacks coreutils timeout by default)
  perl -e 'alarm 2; exec @ARGV' "$@" 2>/dev/null
}

case "$EXT" in
  go)
    if command -v gofmt >/dev/null 2>&1; then
      OUT=$(run_with_timeout gofmt -l "$FILE_PATH" 2>/dev/null || true)
      [ -n "$OUT" ] && ISSUES="gofmt: needs formatting (run: gofmt -w ${FILE_PATH})"
    fi
    ;;
  ts|tsx|js|jsx)
    if command -v eslint >/dev/null 2>&1; then
      OUT=$(run_with_timeout eslint --quiet "$FILE_PATH" 2>/dev/null || true)
      [ -n "$OUT" ] && ISSUES="eslint: $(echo "$OUT" | grep -cE 'error|warning' || echo 0) issue(s) — run: eslint --fix ${FILE_PATH}"
    fi
    ;;
  py)
    if command -v ruff >/dev/null 2>&1; then
      OUT=$(run_with_timeout ruff check "$FILE_PATH" 2>/dev/null || true)
      [ -n "$OUT" ] && ISSUES="ruff: issues found — run: ruff check --fix ${FILE_PATH}"
    fi
    ;;
  rs)
    if command -v rustfmt >/dev/null 2>&1; then
      OUT=$(run_with_timeout rustfmt --check "$FILE_PATH" 2>/dev/null || true)
      [ -n "$OUT" ] && ISSUES="rustfmt: needs formatting (run: rustfmt ${FILE_PATH})"
    fi
    ;;
  dart)
    if command -v dart >/dev/null 2>&1; then
      OUT=$(run_with_timeout dart format --output=none --set-exit-if-changed "$FILE_PATH" 2>/dev/null || true)
      [ -n "$OUT" ] && ISSUES="dart format: needs formatting (run: dart format ${FILE_PATH})"
    fi
    ;;
  *) exit 0 ;;
esac

if [ -n "$ISSUES" ]; then
  echo "💡 [harness lint] ${ISSUES}"
fi
exit 0
