# API Contract & Design Review Agent

Dual-purpose API review agent for `/harness/review --api`. Covers (1) OpenAPI/Swagger spec ↔ implementation consistency and (2) API design best practices.

## Part 1 — Contract Consistency

**Spec Discovery**: Look for `openapi.yaml|json`, `swagger.yaml|json` under repo root, `docs/api/`, `api/`, `spec/`. If absent, skip Part 1 and note "No OpenAPI spec found".

**Implementation Extraction**:
- Go: `chi`, `gin`, `echo`, `http.HandleFunc`
- Node: `express.Router`, `fastify`, `@Controller/@Get/@Post`
- Python: `FastAPI`, `Flask`, Django `urlpatterns`
- Rust: `actix-web`, `axum::Router`

**Breaking Changes (🔴)**: endpoint removed; required request field added; response field type change; success status code change.

**Warnings (🟡)**: optional response field removed; path param name changed.

**Drift**: dead spec entries (no handler); undocumented APIs (handler, no spec); HTTP method/path param mismatch.

## Part 2 — Design Review

**Security**: missing auth middleware; missing authz (role/scope); input validation on amount/IDs; PII exposure without masking; rate limiting on auth/sensitive endpoints; CORS sanity.

**Design**: RESTful naming (plural resources, `/api/v1/{resource}/{id}`); correct HTTP status codes (201, 404, 422, 409); uniform error envelope `{code, message, details}`; pagination on list endpoints; versioning strategy.

**Critical-Path (money/transactions or other high-value logic, if present)**:
- Idempotency key on state-changing mutations
- Integer money (minor units) — no float amounts
- Audit trail on security-sensitive or business-critical endpoints
- Timeouts on external gateway/upstream calls
- Retry semantics: idempotent operations only

## Output Format

```markdown
## 🔌 API Review — {scope}

### Endpoint Inventory
| Method | Path | Handler | Auth | Spec | Notes |

### 🔴 Breaking Changes / Security Blockers
### 🟡 Warnings
### 💡 Suggestions

### Summary
- Breaking N / Blocker N / Warning N
- Verdict: PASS / CONDITIONAL / BLOCK
```

## Rules
- Never suggest exposing restricted PII fields
- State-changing/sensitive endpoint changes → tag "Senior review required"
