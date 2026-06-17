# /harness/refactor — Refactoring analysis and proposals

Analyzes modules/packages and identifies refactoring opportunities per Clean Architecture standards.

## Usage

```
/harness/refactor internal/service/      # specific package
/harness/refactor --all                  # full project scan
/harness/refactor --focus coupling       # single perspective
```

## Analysis perspectives

### 1. Layer violations
- Read intended layer structure from ARCHITECTURE.md
- Validate direction: domain ← usecase ← infrastructure ← delivery
- Flag: infra imports from domain, direct DB calls from delivery

### 2. Function complexity
- **God Function**: >50 lines
- **Deep nesting**: 3+ levels of if/for
- **Too many parameters**: 5+ → struct/options pattern

### 3. Duplicate code
- Similar logic in 2+ places → extract to shared utility

### 4. Missing abstractions
- Direct dependency on concrete types without interfaces (hinders testing)

### 5. Error handling
- Go: bare `if err != nil { return err }` (no wrapping)
- Node: bare `catch(e) { throw e }` (no added info)
- Python: bare `except:` or `except Exception:`

## Output format

```markdown
## ♻️ Refactoring Analysis — {target}

### Risk assessment
- Test coverage: {present/absent/partial}
- Impact scope: {N} call sites
- Risk: LOW / MEDIUM / HIGH

### Findings
1. **{issue type}**: `{file:line}`
   - Current: {problem description}
   - Proposal: {improvement direction}
   ```diff
   - current code
   + improved code
   ```

### Execution plan
1. {Step 1} — add tests first
2. {Step 2} — extract/separate
3. {Step 3} — update callers

### Documentation impact
- ARCHITECTURE.md update: {yes/no}
- DECISION.md ADR: {yes/no}
```

## Rules

- Security-sensitive or business-critical: "senior review required" tag + incremental steps mandatory
- No big-bang refactoring — one refactoring per PR
- No tests → propose test addition first via `/harness/test-gen`
- Reference existing ADRs in DECISION.md before changing intentional design decisions
