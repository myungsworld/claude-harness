#!/usr/bin/env bash
# audit-log.sh — Tool usage audit log (PostToolUse: Write|Edit|Bash)
# Appends file changes and command executions to a daily JSONL log
# for a lightweight, replayable record of what the agent did.

# Scope gate (strict opt-in via ~/.claude-harness/config or ~/.claude-harness/projects)
SCOPE_LIB="$(dirname "$0")/_scope.sh"
if [ -f "$SCOPE_LIB" ]; then
  # shellcheck disable=SC1090
  . "$SCOPE_LIB" && harness_in_scope || exit 0
fi

INPUT=$(cat)

LOG_DIR="${HOME}/.claude/audit-logs"
mkdir -p "$LOG_DIR"

LOG_FILE="${LOG_DIR}/$(date +%Y-%m-%d).jsonl"

TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // "unknown"' 2>/dev/null)
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // "unknown"' 2>/dev/null)
CWD=$(echo "$INPUT" | jq -r '.cwd // "unknown"' 2>/dev/null)
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

case "$TOOL_NAME" in
  Write|Edit)
    FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // .tool_input.filePath // "unknown"' 2>/dev/null)
    jq -cn --arg ts "$TIMESTAMP" --arg sid "$SESSION_ID" --arg tool "$TOOL_NAME" \
           --arg file "$FILE_PATH" --arg cwd "$CWD" \
      '{timestamp:$ts,session:$sid,tool:$tool,file:$file,command:"",cwd:$cwd}' >> "$LOG_FILE"
    ;;
  Bash)
    CMD=$(echo "$INPUT" | jq -r '.tool_input.command // "unknown"' 2>/dev/null | head -c 200)
    jq -cn --arg ts "$TIMESTAMP" --arg sid "$SESSION_ID" --arg tool "$TOOL_NAME" \
           --arg cmd "$CMD" --arg cwd "$CWD" \
      '{timestamp:$ts,session:$sid,tool:$tool,command:$cmd,cwd:$cwd}' >> "$LOG_FILE"
    ;;
esac

exit 0
