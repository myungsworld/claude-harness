# /harness/debug — Structured Debugging Support

Systematically analyzes error messages, stack traces, or unexpected behavior while respecting the project's security and privacy rules.

## Usage

```
/harness/debug "panic: runtime error: index out of range [3]"
/harness/debug                   # Describe the error situation directly
```

## Procedure

### 1. Error Classification
- **Compile/Build**: syntax, type, dependency issues
- **Runtime**: panic, nil pointer, index out of range, timeout
- **Logic**: incorrect results, data inconsistency
- **Infrastructure**: DB connection, network, permissions
- **Test**: test failure, assertion error

### 2. Context Collection
```bash
git log --oneline --since="3 days" -- {error-related files}
git diff HEAD~5 -- {error-related files}
```
- Read error file + related dependencies; trace call chain (caller → callee)

### 3. Hypothesis Generation
List causes by probability: Hypothesis + rationale + verification method

### 4. Fix Proposal
Specific fix code per hypothesis.

### 5. Recurrence Prevention
- Suggest test cases that catch this bug
- Search codebase for similar patterns

## Output Format

```markdown
## 🔍 Debug Analysis

### Error Classification
{category}: {one-line summary}

### Hypotheses (by probability)
1. **{hypothesis}** (probability: high)
   - Rationale: {code evidence}
   - Verification: {how to confirm}
   - Fix:
   ```{lang}
   {fix code}
   ```

### Recent Related Changes
- `{commit_hash}` {message} — {relevance}

### Recurrence Prevention
- Tests to add: {description}
```

## Security Rules

- Debug logs must never contain real PII — use masked values only
- No direct SQL queries against production databases
- Security-sensitive or business-critical bugs → tag "Senior review required"
