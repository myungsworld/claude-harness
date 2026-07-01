#!/usr/bin/env bash
# run.sh — Test runner for the claude-harness bash test suite.
# Runs every test-*.sh in this directory and reports an aggregate pass/fail.
set -uo pipefail

TESTS_DIR="$(cd "$(dirname "$0")" && pwd)"
FAILED=0
RAN=0

for t in "$TESTS_DIR"/test-*.sh; do
  [ -e "$t" ] || continue
  RAN=$((RAN + 1))
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "▶ $(basename "$t")"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  if bash "$t"; then
    echo "✓ $(basename "$t") passed"
  else
    echo "✗ $(basename "$t") FAILED"
    FAILED=$((FAILED + 1))
  fi
  echo ""
done

echo "═══════════════════════════════════════"
if [ "$FAILED" -eq 0 ]; then
  echo "✓ All ${RAN} test file(s) passed"
  exit 0
else
  echo "✗ ${FAILED}/${RAN} test file(s) failed"
  exit 1
fi
