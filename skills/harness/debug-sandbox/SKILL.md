---
name: debug-sandbox
description: "[sandboxed execution] Hypothesis-driven debugging with correlation to recent changes; proposes recurrence-prevention tests."
context: fork
allowed-tools: Bash Read Glob Grep
model: sonnet
effort: high
argument-hint: "[error_message_or_description]"
---

# Debugging

Error: `$ARGUMENTS`

## Recent Change History

```!
git log --oneline -10 2>/dev/null || echo "No git history"
```

## Procedure

1. **Classify**: compile / runtime / logic / infrastructure / test
2. **Gather context**: read error-related files, review recent changes, trace call chain backwards
3. **Hypotheses**: list by probability — rationale + verification method per hypothesis
4. **Fix proposals**: concrete code per hypothesis
5. **Recurrence prevention**: test cases that would catch this bug

## Security Rules

- No real PII in debug output — use masked versions
- No SQL against production DB
- Security-sensitive or business-critical bugs → tag "senior review required"
