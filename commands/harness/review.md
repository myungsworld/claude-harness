# /harness/review — Unified Code Review (Quality, Security, Perf, API, DB)

Single-pass review of staged changes or a specified range. Delegates to specialized agents based on flags or context.

## Usage

```
/harness/review                      # Standard unified review (Quality + Security)
/harness/review --security           # Deep dive security review (security-reviewer)
/harness/review --perf               # Deep dive performance review (perf)
/harness/review --api                # API design & contract review (api-contract)
/harness/review --db                 # DB migration safety review (db-migrate)
```

## Procedure

### 1. Collect Targets
Collect changed files via `git diff --cached --name-only` (default) or `git diff HEAD~N`.

### 2. Standard Review (Code Quality & Security)
- **Architecture**: Clean Architecture layer violations.
- **Code style**: Context/error wrapping, strict types, ownership.
- **Complexity**: 50+ line functions, 3+ nesting levels, 5+ params.
- **Security (CRITICAL)**: Hardcoded secrets, PII (e.g. national IDs, card numbers/PAN, emails, phone numbers), SQL injection, unsafe eval/exec.
- **Security (WARNING)**: PII in logs, `.env` changes, auth/sensitive flow changes.

### 3. Specialized Reviews (Triggered by Flags or Auto-detection)
- **`--perf`**: N+1 queries, unbounded loops, resource leaks, missing indexes.
- **`--api`**: OpenAPI spec consistency, breaking change detection.
- **`--db`**: DB migration lock risks, destructive operations (DROP/TRUNCATE).

### 4. Report
Provide a unified markdown report categorizing findings into:
- 🔴 **CRITICAL** (Must fix before commit)
- 🟡 **WARNING** (Recommended)
- 💡 **Suggestions**

Verdict: ✅ PASS / ⚠️ CONDITIONAL / ❌ FAIL
