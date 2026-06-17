---
name: api-scanner
context: fork
description: Scans codebase for API endpoint definitions and generates an inventory.
allowed-tools: Bash Read Glob Grep
model: sonnet
effort: high
disable-model-invocation: true
---

# api-scanner — API Endpoint Extraction

Scans routers/handlers and generates an endpoint inventory.

## Dynamic Context

Project type:
!command ls go.mod Cargo.toml package.json pyproject.toml 2>/dev/null

Existing OpenAPI spec:
!command ls openapi.yaml openapi.json swagger.yaml swagger.json docs/api/*.yaml 2>/dev/null | head -3

## Procedure

`$ARGUMENTS` restricts scope to a specific directory.

### 1. Router/Handler Discovery

#### Go (chi/gin/echo/stdlib)
```bash
grep -rn 'r\.\(Get\|Post\|Put\|Delete\|Patch\|Handle\|HandleFunc\|Route\|Group\|Mount\)(' --include="*.go" .
grep -rn 'e\.\(GET\|POST\|PUT\|DELETE\|PATCH\)(' --include="*.go" .
```

#### Node (Express/Fastify/NestJS)
```bash
grep -rn 'router\.\(get\|post\|put\|delete\|patch\)\|app\.\(get\|post\|put\|delete\)' --include="*.ts" --include="*.js" .
grep -rn '@\(Get\|Post\|Put\|Delete\|Patch\|Controller\)(' --include="*.ts" .
```

#### Python (FastAPI/Flask/Django)
```bash
grep -rn '@app\.\(get\|post\|put\|delete\|patch\)\|@router\.\(get\|post\|put\|delete\)' --include="*.py" .
grep -rn 'path(\|re_path(' --include="*.py" .
```

#### Rust (Actix/Axum)
```bash
grep -rn '#\[get\|#\[post\|#\[put\|#\[delete\|\.route(' --include="*.rs" .
```

### 2. Extract Per Endpoint

- HTTP method, path pattern, handler name, middleware (auth/rate-limit), file:line

### 3. Inventory Format

```markdown
## 🌐 API Endpoint Inventory — {project}

### Endpoints ({N} total)
| # | Method | Path | Handler | Auth | File:Line |
|---|--------|------|---------|------|-----------|
| 1 | POST | /api/v1/orders | createOrder | ✓ JWT | internal/handler/handler.go:45 |

### Middleware Stack
| Middleware | Scope | File |
|------------|-------|------|
| JWT Auth | /api/v1/* | middleware/auth.go |

### Warnings
- ⚠️ Endpoints without authentication: {list}
- ⚠️ Endpoints missing from OpenAPI spec: {list}
```

## Rules

- `/internal/`, `/admin/` endpoints → separate section
- Sensitive endpoints (auth/money) → 🔒 icon
- Compare against ARCHITECTURE.md API section for discrepancies
- Trace all route registration locations if spread across files
