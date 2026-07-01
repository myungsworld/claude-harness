#!/usr/bin/env bash
# post-edit.sh — Generic secret/PII pattern scan (PostToolUse: Write|Edit)
# 🔴 CRITICAL → block (JSON deny) | 🟡 WARNING → warn only
# Generic baseline only — each project's .gitleaks.toml is the final line of defense.
# Uses perl regex: macOS BSD grep lacks -P support.

# Scope gate (strict opt-in via ~/.claude-harness/config or ~/.claude-harness/projects)
SCOPE_LIB="$(dirname "$0")/_scope.sh"
if [ -f "$SCOPE_LIB" ]; then
  # shellcheck disable=SC1090
  . "$SCOPE_LIB" && harness_in_scope || exit 0
fi

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // .tool_input.filePath // empty' 2>/dev/null)

if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
  exit 0
fi

# Code/config files only
EXT="${FILE_PATH##*.}"
case "$EXT" in
  go|ts|tsx|js|jsx|py|rs|env|toml|yml|yaml|json|sh|sql|tf|cfg|xml|properties|conf) ;;
  *) exit 0 ;;
esac

CRITICAL_ITEMS=()
WARN_ITEMS=()

# perl regex scan (macOS + Linux compatible)
# Optional 5th arg: perl regex for lines to EXCLUDE from the match (allowlist).
check_pattern() {
  local label="$1" level="$2" pattern="$3" fix="$4" exclude="${5:-}"
  local match
  if [ -n "$exclude" ]; then
    match=$(perl -ne "print if /${pattern}/" "$FILE_PATH" 2>/dev/null \
            | perl -ne "print unless /${exclude}/" | head -1)
  else
    match=$(perl -ne "print if /${pattern}/" "$FILE_PATH" 2>/dev/null | head -1)
  fi
  if [ -n "$match" ]; then
    if [ "$level" = "CRITICAL" ]; then
      CRITICAL_ITEMS+=("🔴 ${label}: ${FILE_PATH}\n   💡 FIX: ${fix}")
    else
      WARN_ITEMS+=("🟡 ${label}: ${FILE_PATH}\n   💡 FIX: ${fix}")
    fi
  fi
}

# 1. Private key block
check_pattern "Private key material detected" "CRITICAL" \
  '-----BEGIN (RSA |EC |OPENSSH |DSA |PGP )?PRIVATE KEY-----' \
  "Never commit private keys. Move to a secrets manager and reference at runtime."

# 2. Cloud access key id (AWS-style, generic)
check_pattern "Cloud access key id detected" "CRITICAL" \
  '\b(AKIA|ASIA)[0-9A-Z]{16}\b' \
  "Move credentials to environment variables / a secrets manager; rotate the exposed key."

# 3. Card PAN (Visa/MC/Amex/Discover)
check_pattern "Card PAN detected" "CRITICAL" \
  '\b(?:4\d{12,18}|5[1-5]\d{14}|3[47]\d{13}|6011\d{12})\b' \
  "Use a test card number (4111-1111-1111-1111) or apply PAN masking."

# 4. Generic hardcoded secret
check_pattern "Suspected hardcoded secret" "WARN" \
  '(?i)(password|passwd|api_key|apikey|secret_key|access_token)\s*[:=]\s*["\x27][^"\x27]{8,}' \
  "Move to .env + a secrets manager; keep only environment variable references in code."

# CRITICAL → hard block
if [ ${#CRITICAL_ITEMS[@]} -gt 0 ]; then
  REASON="⛔ [harness] CRITICAL secret/PII violation detected — blocking this edit:\n"
  for item in "${CRITICAL_ITEMS[@]}"; do
    REASON="${REASON}\n${item}"
  done
  REASON="${REASON}\n\nFix the violations, then retry."

  jq -n --arg reason "$(echo -e "$REASON")" '{
    decision: "block",
    reason: $reason
  }'
  exit 0
fi

# WARNING only → no block
if [ ${#WARN_ITEMS[@]} -gt 0 ]; then
  echo ""
  echo "⚠️  [harness] Notices:"
  for item in "${WARN_ITEMS[@]}"; do
    echo -e "$item"
  done
  echo ""
  echo "Please review before committing. gitleaks is the final line of defense."
fi

exit 0
