---
name: test-gen
description: Generate standard test code with mandatory critical-path scenarios (amount boundaries, concurrency, idempotency). Synthetic PII only.
context: fork
allowed-tools: Bash Read Write Edit Glob Grep
model: sonnet
effort: high
argument-hint: "<file_path> [--focus <function_name>]"
---

# Test Generation

Target: `$ARGUMENTS`

## Project Detection

```!
ls go.mod package.json Cargo.toml pyproject.toml 2>/dev/null || echo "unknown"
```

## Procedure

1. Read target file → extract public functions/methods
2. Check for existing test file → identify framework and style patterns
3. Identify missing test cases
4. Generate tests per project standards

## Required Cases (Critical-Path)

- **Happy path**
- **Errors/exceptions**: invalid input, not found, timeout
- **Boundary values**: 0 amount, negative, max value, empty string
- **Amount precision**: BigDecimal/int64 cents rounding
- **Concurrency**: race condition (where applicable)

## Synthetic Data Only

| Field | Value |
|-------|-------|
| National ID | `000000-0000000` (obvious placeholder) |
| Card | `4111111111111111` (standard test PAN) |
| Name | `John Doe`, `홍길동` |
| Phone | `010-0000-0000` |
| Email | `test@example.com` |
| API key | `test-api-key-xxx` |

## Language Rules

- **Go**: `testing` + `testify/assert`, `Test{Func}_{Scenario}`, table-driven
- **Node**: auto-detect Jest/Vitest, `describe/it`
- **Python**: pytest, `@pytest.mark.parametrize`, fixtures
- **Rust**: `#[cfg(test)] mod tests`, `#[should_panic]`

## Verification

Run generated tests after writing:
- Go: `go test -v -run {TestName} ./...`
- Node: `npx jest --testPathPattern {file}`
- Python: `pytest -v {file}`
- Rust: `cargo test {test_name}`

Security-sensitive or business-critical tests → tag "senior review required".
