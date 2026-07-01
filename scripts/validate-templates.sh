#!/usr/bin/env bash
# validate-templates.sh — Template variable consistency check.
#
# 1. Extract {{VAR}} placeholders used across templates/
# 2. Compare against the variables bootstrap.sh actually substitutes
# 3. Report missing (no substitution logic) / unused (dead) variables, exit non-zero on missing
#
# Optional: --check-rendered <dir> verifies a rendered output dir has no stray {{VAR}}.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BOOTSTRAP="$ROOT/scripts/bootstrap.sh"

# Variables bootstrap.sh knows how to substitute (from its `s|{{VAR}}|...|g` sed rules)
known="$(grep -oE 's\|\{\{[A-Z_]+\}\}\|' "$BOOTSTRAP" \
  | grep -oE '\{\{[A-Z_]+\}\}' | sed 's/[{}]//g' | sort -u)"

# Variables actually used in templates
used="$(grep -rhoE '\{\{[A-Z_]+\}\}' "$ROOT/templates" \
  | sed 's/[{}]//g' | sort -u)"

fail=0

echo "== Known substitution variables (bootstrap.sh) =="
while IFS= read -r v; do [ -n "$v" ] && echo "  - $v"; done <<< "$known"
echo
echo "== Variables used in templates =="
while IFS= read -r v; do [ -n "$v" ] && echo "  - $v"; done <<< "$used"
echo

missing="$(comm -23 <(echo "$used") <(echo "$known") || true)"
if [ -n "$missing" ]; then
  echo "❌ Used in templates but not substituted by bootstrap.sh:"
  while IFS= read -r v; do [ -n "$v" ] && echo "  - $v"; done <<< "$missing"
  fail=1
fi

unused="$(comm -13 <(echo "$used") <(echo "$known") || true)"
if [ -n "$unused" ]; then
  echo "⚠️  Substituted by bootstrap.sh but unused in templates (review for removal):"
  while IFS= read -r v; do [ -n "$v" ] && echo "  - $v"; done <<< "$unused"
fi

# Check a rendered output dir for unresolved {{...}} placeholders
if [ "${1:-}" = "--check-rendered" ] && [ -n "${2:-}" ]; then
  target="$2"
  stray="$(grep -rn '{{[A-Z_]*}}' "$target" 2>/dev/null || true)"
  if [ -n "$stray" ]; then
    echo "❌ Unresolved placeholders remain in rendered output:"
    while IFS= read -r v; do [ -n "$v" ] && echo "  $v"; done <<< "$stray"
    fail=1
  fi
fi

if [ "$fail" -eq 0 ]; then
  echo "✅ Template variable consistency OK"
fi
exit "$fail"
