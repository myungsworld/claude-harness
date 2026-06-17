---
name: refactor-sandbox
description: "[sandboxed execution] Analyze refactoring opportunities against Clean Architecture; present safe execution plan. Tests first, incremental."
context: fork
agent: Explore
allowed-tools: Read Glob Grep
model: sonnet
effort: high
argument-hint: "<path> [--focus coupling|complexity|duplication]"
---

# Refactoring Analysis

Target: `$ARGUMENTS`

## Project Context

```!
cat ARCHITECTURE.md 2>/dev/null | head -50 || echo "ARCHITECTURE.md not found"
echo "---"
cat DECISION.md 2>/dev/null | head -30 || echo "DECISION.md not found"
```

## Analysis Dimensions

1. **Layer violations**: Dependency direction in ARCHITECTURE.md vs. actual imports
2. **Complexity**: Functions 50+ lines, nesting 3+ levels, parameters 5+
3. **Duplication**: Similar logic in 2+ places
4. **Missing abstraction**: Concrete-type dependency without interfaces
5. **Error handling**: Propagation without wrapping, bare except

## Principles

- One refactoring per PR
- Confirm tests exist before refactoring; if absent, guide to `/harness/test-gen`
- Check DECISION.md ADRs before changing intentional design
- Security-sensitive or business-critical logic → tag "senior review required"

## Output

Risk assessment + findings + diff-format proposals + step-by-step execution plan.
State explicitly whether ARCHITECTURE.md/DECISION.md updates are needed.
