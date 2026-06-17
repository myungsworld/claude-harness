# /harness/work — Daily Development Workflow

Unified command for planning, tracking, and executing tasks.

## Usage

```
/harness/work plan "Add Redis cache layer"  # Heavy track: planner -> generator -> evaluator
/harness/work fast "Fix typo in handler.go" # Fast-track: direct edit -> review -> ship
/harness/work next                          # Continue next planned task
/harness/work done FEAT-003                 # Mark task as done
/harness/work status                        # View current progress
```

## Fast-Track Workflow (Hotfixes & Simple Tasks)
For simple bug fixes, typos, or minor adjustments, bypass the heavy `planner` and `evaluator` overhead.
1. **Code:** Make the changes directly.
2. **Review:** Run `/harness/review` to quickly verify code quality and security.
3. **Ship:** Run `/harness/ship` to create the PR immediately.

## Heavy Track (Standard Flow)
Uses Anthropic's harness pattern (Planner → Generator → Evaluator).
Managed via `.claude/progress.json`.

1. **`work plan`**: Uses `planner` agent to break down tasks into phases.
2. **`work next`**: Selects the next planned task, sets to `in-progress`.
3. **`work eval`**: Uses `evaluator` agent to verify the current phase.
4. **`work done`**: Marks task `done`. Ensures tests pass and prompts for ADR/Docs if needed.
