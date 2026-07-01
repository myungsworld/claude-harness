---
name: debug
description: "Use when a test fails, error occurs, or behavior is unexpected — triggers on test failures, runtime errors, and unexpected outputs."
---

# Debug — Systematic Debugging

## Iron Law

NO FIXES WITHOUT ROOT CAUSE INVESTIGATION FIRST. Symptom fixes are whack-a-mole debugging.

## Process

### 0. Recall
- Grep `$HARNESS_DIR/memory/INDEX.md` for the error message or file name
- If a past `resolution` or `pattern` entry exists, apply it directly

### 1. Observe
- Read the full error message and stack trace
- Identify: What was expected? What actually happened?
- Note the exact file, line, and function

### 2. Hypothesize
Form 2-3 possible causes. Rank by likelihood.

### 3. Isolate
- **Narrow the scope**: Binary search through recent changes
- **Reproduce minimally**: Smallest input that triggers the error
- **Check assumptions**: Print/log intermediate values
- **Bisect**: `git log --oneline -10` — when did it last work?

### 4. Fix
- Fix the root cause, not the symptom
- If the fix is a workaround, add a TODO with explanation

### 5. Verify
- Run the failing test — must pass now
- Run the full test suite — no regressions
- If this was a bug, the regression test stays

### 6. Record
- If fix involved 3+ debug steps, Write a `resolution` memory to `$HARNESS_DIR/memory/` (+ INDEX.md line)
- Include: error category, root cause, solution approach

## When to Trigger
- Any test failure during `/go` execution
- Runtime error in tool output
- "Unexpected" in any output

## Evidence Required

- [ ] Root cause identified: one sentence explaining WHY it broke
- [ ] Fix applied: diff showing the change
- [ ] Previously failing test now passes (show output)
- [ ] Full test suite passes (no regressions)
- [ ] If bug came from a pattern, regression test added

**"It works now" without root cause = symptom patch, not a fix.**

## Red Flags
- Changing random things hoping something works
- More than 3 retry attempts without forming a new hypothesis
- Suppressing errors instead of fixing them
