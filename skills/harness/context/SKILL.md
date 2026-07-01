---
name: context
description: "Context window management. Triggers when context > 70%, conversation has many tool calls, or before starting a large new task. Preserves task state to $HARNESS_DIR/sessions/, generates a compaction summary, and relies on the resume hook to reload snapshot + memory + evolved skills."
---

# Context — Context Window Management

## Iron Law

NEVER LET CONTEXT OVERFLOW SILENTLY. A truncated context produces wrong answers with false confidence. Snapshot before it's too late.

## When to Trigger
- Context usage exceeds 70% of the model's window
- Conversation has accumulated many tool calls (20+) with large outputs
- Before starting a large, multi-file task that will generate extensive output
- When switching to a completely different task within the same session
- When the `/epic:context` command is invoked

## Process

### 1. Detect State

Assess the current context load before proceeding:

```
- Estimate used context vs. model limit
- Count significant tool call outputs (file reads, search results, bash output)
- Check if the current task is still active or a new task is starting
```

If context < 70% and no new large task: skip compaction, proceed normally.

### 2. Snapshot Active Task State

Save the current task state to `$HARNESS_DIR/sessions/`:

```bash
HARNESS_DIR="${HARNESS_DIR:-$HOME/.claude-harness}"
SESSION_DIR="$HARNESS_DIR/sessions"
mkdir -p "$SESSION_DIR"

# Filename: snapshot-{YYYYMMDD-HHMMSS}.md
SNAPSHOT="$SESSION_DIR/snapshot-$(date +%Y%m%d-%H%M%S).md"
```

Snapshot file must include:

```markdown
# Session Snapshot — {timestamp}

## Active Task
{One-sentence description of what was being worked on}

## Progress
- [x] Completed steps (list each)
- [ ] Remaining steps (list each)

## Key Decisions Made
{Bullet list of important choices and rationale}

## Files Modified
{List of absolute file paths changed or read}

## Blockers / Open Questions
{Any unresolved issues}

## Resume Command
{The exact command or instruction to resume from this point}
```

### 3. Generate Compaction Summary

After saving the snapshot, output a concise summary to the conversation:

```
## Context Compacted

**Task**: {description}
**Progress**: {N}/{M} steps complete
**Snapshot**: {absolute path to snapshot file}
**Resume**: {short instruction for how to continue}

Context has been compacted. The resume hook will reload this snapshot + memory + evolved skills on next session start.
```

### 4. Prune In-Memory Context

Release large, no-longer-needed context:
- Summarize large file contents already read (keep only relevant lines)
- Discard stale bash output beyond what's referenced in the snapshot
- Keep only: current file being edited, current test output, current error message

### 5. Resume Protocol

When resuming from a snapshot (e.g., after `/harness/setup` or a new session):

```
1. Read $HARNESS_DIR/sessions/snapshot-{latest}.md
2. Project memory is auto-recalled at session start (MEMORY.md index + entries)
3. Re-load evolved skills from $HARNESS_DIR/evolved/
4. Report: "Resumed from snapshot {filename}. Continuing: {task description}."
5. Execute the Resume Command from the snapshot
```

## Snapshot Retention

- Keep the 10 most recent snapshots in `$HARNESS_DIR/sessions/`
- Snapshots older than 7 days may be pruned unless marked `keep: true` in frontmatter
- Never delete a snapshot with unresolved blockers

## Anti-Rationalization

| Excuse | Rebuttal | What to do instead |
|--------|----------|--------------------|
| "I'll remember the context" | You won't. Context truncation is silent and produces wrong outputs. | Snapshot now. Takes 30 seconds and prevents hours of confusion. |
| "We're almost done, no need to compact" | Almost done is not done. A truncated context fails at the finish line. | Snapshot anyway. Resume is instant. |
| "The model handles context automatically" | Automatic truncation discards the oldest context — often the task definition. | Explicit snapshotting preserves what matters. |
| "Compaction interrupts flow" | A corrupted task state interrupts flow permanently. | Compact early, resume cleanly. |

## Evidence Required

Before claiming context is managed:

- [ ] Snapshot file exists at `$HARNESS_DIR/sessions/snapshot-{timestamp}.md`
- [ ] Snapshot contains: task description, completed steps, remaining steps, files modified
- [ ] Compaction summary printed to conversation
- [ ] Resume command is specific enough to continue without re-reading context

**A snapshot without a resume command is incomplete.**

## Red Flags
- Continuing to generate large outputs after context is already >80%
- Snapshot file missing the "Remaining steps" section
- Resume command says "continue the task" with no specifics
- Not snapshotting before starting a multi-file refactor
