---
name: agent-introspection
description: "Use when the agent is stuck in a loop, repeated failures occur, or context seems overwhelming — triggers on 3+ consecutive failures, circular retry patterns, and unproductive debugging sessions. Performs root cause analysis and proposes a strategy switch."
---

# Agent Introspection — Loop and Failure Detection

## Iron Law

STOP BEFORE THE FOURTH RETRY. Repeating the same action expecting different results is not debugging — it is thrashing. Detect the pattern, name the root cause, switch strategy.

## When to Trigger
- 3+ consecutive tool calls fail with similar errors
- Same file/function edited and reverted more than twice
- Debugging session exceeded 10 tool calls without resolution
- Agent looping between two states (A → B → A → B)
- User says "you've tried this already" or "you're going in circles"
- Same error message appears for the 3rd time
- `/epic:agent-introspection` invoked

## Process

### 1. Halt and Audit

Stop all tool calls. Do not retry. Output:

```
Introspection triggered. Auditing recent actions:

Failures detected: {N}
Pattern: {e.g., "edit X → test fails → revert X → repeat"}
Last error message: {exact error text}
Files most recently modified: {list}
Hypothesis at start of session: {what was assumed}
```

### 2. Classify the Failure Pattern

| Pattern | Signature | Root Cause Category |
|---------|-----------|---------------------|
| **Fix-Revert Loop** | File edited → test fails → file reverted → same edit attempted | Wrong assumption about what the test expects |
| **Dependency Chase** | Fix A → breaks B → fix B → breaks A | Tight coupling; fixing symptoms, not the cause |
| **Symptom Masking** | Error suppressed → new error appears → suppressed again | Root cause not identified |
| **Tool Misfire** | Same tool called 3+ times with minor variations | Wrong tool or incorrect usage |
| **Scope Creep Spiral** | Expanding scope → more failures | Too many changes; lost the original goal |
| **Assumption Blindspot** | Solution is correct but premise is wrong | Incorrect mental model |

### 3. Root Cause Analysis

```
## Root Cause Analysis

### What was expected to happen?
{assumption driving the fix}

### What actually happened?
{observed outcome, verbatim if possible}

### Why did the assumption fail?
Option A: The code behaves differently than assumed
Option B: The test is testing the wrong thing
Option C: The environment is different from expected
Option D: The dependency/API works differently than assumed
Option E: The problem is upstream of where changes were made

### Evidence for the selected option:
{specific file line, error output, or tool result}
```

### 4. Strategy Switch

| Root Cause | New Strategy |
|------------|--------------|
| Wrong code assumption | Read the actual implementation before touching it |
| Test mismatch | Read the test — understand what it actually asserts |
| Environment issue | Check versions, env vars, running services |
| Upstream dependency | Trace to the source — read dependency code or docs |
| Scope creep | Revert all changes, restart with minimal scope |
| Missing context | Stop and ask the user |

### 5. Announce and Proceed

```
## Strategy Switch

**Previous approach**: {what was tried}
**Why it failed**: {root cause in one sentence}
**New approach**: {specific next action}
**First step**: {exact tool call or question to ask}
```

Do not act until this announcement is visible.

### 6. Scope Reduction

If too many simultaneous changes are involved:

```
Scope reduction applied:
- All changes since {checkpoint} will be reverted
- New scope: {single, minimal change only}
- Success criterion: {exactly one thing that must be true}
```

## Self-Calibration Questions

Before resuming, answer all:

1. Do I understand what the error message actually means?
2. Have I read the actual code in the failing file, or am I working from memory?
3. Is the test I'm trying to pass testing the right behavior?
4. Am I solving the stated problem, or a related-but-different problem I invented?
5. Is there information only the user can provide?

If any answer is "no" or "unsure" — stop and address that gap before writing a single line of code.

## Evidence Required

- [ ] Failure pattern named (from the table above)
- [ ] Root cause identified with supporting evidence (not speculation)
- [ ] Previous approach explicitly abandoned
- [ ] New strategy stated in one sentence
- [ ] First concrete step of new strategy specified
- [ ] Self-calibration questions answered

**Resuming without completing this process means the loop will restart.**

## Red Flags
- Saying "let me try a slightly different approach" without naming the root cause
- Reverting changes and then making the same change again
- The same error message appearing in tool output for the third time
- Editing a file already edited and reverted in this session
- More than 3 bash/tool calls in a row without a clear hypothesis
