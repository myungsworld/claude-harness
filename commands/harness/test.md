# /harness/test — Unified Testing Suite

Generates tests, checks coverage, and verifies API contracts.

## Usage

```
/harness/test gen src/service/handler.go  # Generate test code
/harness/test coverage                    # Check test coverage for recent changes
/harness/test api-contract                # Verify OpenAPI implementation
```

## Procedures

### `test gen` (Test Generation)
1. **Detect Language**: Framework matched to Go (testing), Node (Jest), Python (pytest), Rust (cargo test).
2. **Critical-Path Required Cases**:
   - Happy path, Error/exception, Boundary values.
   - Numeric/money amounts (Decimal/rounding), when applicable.
   - Concurrency (Race conditions).
3. **Security**: Only use synthetic data. Real PII is strictly prohibited — use obvious fakes only (e.g. test card `4111-1111-1111-1111`, `test@example.com`).

### `test coverage` (Coverage Analysis)
1. Run language-specific coverage tools (`go test -cover`, `jest --coverage`, etc.).
2. Highlight missing coverage in critical business logic, especially security-sensitive/auth paths.

### `test api-contract` (API Contract Verification)
1. Extract API endpoints using `api-scanner` skill.
2. Compare implementation against the project's OpenAPI/Swagger specification.
3. Flag any breaking changes or missing fields.
