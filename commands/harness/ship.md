# /harness/ship — PR Creation & Gate Check

Creates PRs and enforces evaluation gates. Consolidates PR flow.

## Usage

```
/harness/ship          # Eval check → PR creation
/harness/ship --draft  # Draft PR (GitHub only)
/harness/ship --skip   # Direct PR creation (skip Eval gate)
```

## Procedure

### 1. Eval Gate (`evaluator`) (Unless `--skip` is used)
1. **Code quality**: Functions ≤50 lines, nesting ≤3, no missing error handling.
2. **Tests**: Coverage for changed logic, critical-path scenarios, passing tests.
3. **Security**: No hardcoded PII/secrets, no SQL injection.
4. **Performance**: No N+1 queries, bounded loops.
5. **Docs**: Verify ARCHITECTURE.md / DECISION.md if major structural changes occurred.

If **PASS** or **CONDITIONAL**, proceed to Step 2.
If **FAIL**, halt and show required fixes.

### 2. PR Creation
1. Create PR with `gh pr create` (GitHub default).
2. On a non-GitHub remote, substitute its PR CLI — e.g. GitLab `glab mr create`, Bitbucket `bb pr create`, AWS CodeCommit `aws codecommit create-pull-request`.
3. Draft PRs only supported for GitHub.
4. Include Eval result summary in the Verification section of the PR body.
