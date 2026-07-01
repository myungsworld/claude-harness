#!/usr/bin/env bash
# affected-packages.sh — Extract affected packages/modules from changed files.
#
# Reads a changed-file list from stdin or args and emits language-specific
# test targets (for selective test runs in lefthook pre-push, CI, etc.).
#
# Usage:
#   git diff --name-only origin/HEAD...HEAD | ./scripts/affected-packages.sh go
#   ./scripts/affected-packages.sh python file1.py file2.py
#   git diff --name-only | ./scripts/affected-packages.sh auto

set -euo pipefail

LANG="${1:-auto}"
shift 2>/dev/null || true

# Collect changed files: args take precedence over stdin
if [ $# -gt 0 ]; then
  CHANGED=$(printf '%s\n' "$@")
else
  CHANGED=$(cat)
fi

[ -z "$CHANGED" ] && exit 0

case "$LANG" in
  go)
    # Go: changed-file directories → Go package paths
    echo "$CHANGED" \
      | grep '\.go$' \
      | sed 's|/[^/]*$||' \
      | sort -u \
      | sed 's|^|./|' \
      | sed 's|$|/...|'
    ;;

  node|ts|js)
    # Node: changed .ts/.js files (for jest --findRelatedTests)
    echo "$CHANGED" \
      | grep -E '\.(ts|tsx|js|jsx)$' \
      | grep -v '\.test\.\|\.spec\.\|__test__' \
      | sort -u
    ;;

  python|py)
    # Python: changed .py files (pytest targets)
    echo "$CHANGED" \
      | grep '\.py$' \
      | grep -v '__pycache__\|\.pyc' \
      | sort -u
    ;;

  rust|rs)
    # Rust: crate name owning each changed file
    echo "$CHANGED" \
      | grep '\.rs$' \
      | while read -r f; do
          dir="$f"
          while [ "$dir" != "." ] && [ "$dir" != "/" ]; do
            dir=$(dirname "$dir")
            if [ -f "$dir/Cargo.toml" ]; then
              grep -m1 '^name\s*=' "$dir/Cargo.toml" | sed 's/.*"\(.*\)".*/\1/'
              break
            fi
          done
        done \
      | sort -u
    ;;

  auto)
    # Auto-detect by project marker
    if [ -f "go.mod" ] || ls */go.mod >/dev/null 2>&1; then
      exec "$0" go <<< "$CHANGED"
    elif [ -f "Cargo.toml" ]; then
      exec "$0" rust <<< "$CHANGED"
    elif [ -f "pyproject.toml" ] || [ -f "setup.py" ]; then
      exec "$0" python <<< "$CHANGED"
    elif [ -f "package.json" ]; then
      exec "$0" node <<< "$CHANGED"
    fi
    ;;
esac
