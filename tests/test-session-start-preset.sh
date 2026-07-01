#!/usr/bin/env bash
set -euo pipefail

# Test: stack preset injection in hooks/session-start.sh
# Verifies cold-start hints appear for each detected stack type.

HOOK="$(cd "$(dirname "$0")/.." && pwd)/hooks/session-start.sh"
PASS=0
FAIL=0
TOTAL=0

assert_contains() {
  local label="$1" haystack="$2" needle="$3"
  TOTAL=$((TOTAL + 1))
  if echo "$haystack" | grep -qF "$needle"; then
    PASS=$((PASS + 1))
  else
    FAIL=$((FAIL + 1))
    echo "FAIL [$label]: expected to find '$needle'" >&2
  fi
}

assert_not_contains() {
  local label="$1" haystack="$2" needle="$3"
  TOTAL=$((TOTAL + 1))
  if echo "$haystack" | grep -qF "$needle"; then
    FAIL=$((FAIL + 1))
    echo "FAIL [$label]: should NOT find '$needle'" >&2
  else
    PASS=$((PASS + 1))
  fi
}

# Run hook in a temp git repo with a given marker file
run_hook_with_marker() {
  local marker="$1"
  local tmpdir
  tmpdir=$(mktemp -d)
  # Init a git repo so git commands don't fail
  git -C "$tmpdir" init -q
  git -C "$tmpdir" commit --allow-empty -m "init" -q

  # Create marker file
  if [ -n "$marker" ]; then
    touch "$tmpdir/$marker"
  fi

  # Create scope config so scope gate passes
  mkdir -p "$tmpdir/.claude-harness"
  echo "SCOPE_PARENTS=(\"$tmpdir\")" > "$tmpdir/.claude-harness/config"

  (
    cd "$tmpdir"
    HOME="$tmpdir" bash "$HOOK" 2>/dev/null || true
  )

  rm -rf "$tmpdir"
}

echo "=== Stack preset injection tests ==="

# Test: go
OUT=$(run_hook_with_marker "go.mod")
assert_contains "go-preset" "$OUT" "Stack (go):"
assert_contains "go-test" "$OUT" "go test ./... -race"
assert_contains "go-lint" "$OUT" "golangci-lint run"

# Test: rust
OUT=$(run_hook_with_marker "Cargo.toml")
assert_contains "rust-preset" "$OUT" "Stack (rust):"
assert_contains "rust-clippy" "$OUT" "cargo clippy"

# Test: python
OUT=$(run_hook_with_marker "pyproject.toml")
assert_contains "python-preset" "$OUT" "Stack (python):"
assert_contains "python-ruff" "$OUT" "ruff check"

# Test: node
OUT=$(run_hook_with_marker "package.json")
assert_contains "node-preset" "$OUT" "Stack (node):"
assert_contains "node-eslint" "$OUT" "eslint"

# Test: flutter
OUT=$(run_hook_with_marker "pubspec.yaml")
assert_contains "flutter-preset" "$OUT" "Stack (flutter):"
assert_contains "flutter-analyze" "$OUT" "flutter analyze"

# Test: unknown (no marker)
OUT=$(run_hook_with_marker "")
assert_not_contains "unknown-no-preset" "$OUT" "Stack ("

# Test: flutter takes precedence over node (both pubspec.yaml and package.json)
tmpdir=$(mktemp -d)
git -C "$tmpdir" init -q
git -C "$tmpdir" commit --allow-empty -m "init" -q
touch "$tmpdir/pubspec.yaml" "$tmpdir/package.json"
mkdir -p "$tmpdir/.claude-harness"
echo "SCOPE_PARENTS=(\"$tmpdir\")" > "$tmpdir/.claude-harness/config"
OUT=$(cd "$tmpdir" && HOME="$tmpdir" bash "$HOOK" 2>/dev/null || true)
rm -rf "$tmpdir"
assert_contains "flutter-precedence" "$OUT" "Stack (flutter):"
assert_not_contains "flutter-not-node" "$OUT" "Stack (node):"

echo ""
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && echo "ALL TESTS PASSED" || exit 1
