---
name: secure
description: "Use when auth, database, API, infrastructure, or secrets-related code is modified — triggers on authentication, SQL queries, API endpoints, environment variables, and infrastructure config."
---

# Secure — Security Review

## Iron Law

NO DEPLOYMENT WITHOUT SECURITY REVIEW OF ALL CHANGED FILES. Every code change is a potential attack vector.

## When to Trigger
- Authentication or authorization code changed
- Database queries written or modified
- API endpoints added or changed
- Environment variables or secrets referenced
- File upload, user input parsing, or serialization code
- Infrastructure config (Docker, K8s, CI/CD)

## Checklist

### Injection
- [ ] All user input sanitized/escaped before use in queries
- [ ] Parameterized queries used (no string concatenation in SQL)
- [ ] No `eval()`, `exec()`, or template injection vectors

### Authentication & Authorization
- [ ] Auth checks on every protected endpoint
- [ ] Tokens validated and not just decoded
- [ ] Session expiry and refresh logic correct
- [ ] No hardcoded credentials or secrets in code

### Data Exposure
- [ ] Sensitive data not logged (passwords, tokens, PII)
- [ ] API responses don't leak internal details
- [ ] Error messages don't reveal system internals
- [ ] `.env` files in `.gitignore`

### Access Control
- [ ] RBAC/permissions checked before data access
- [ ] No IDOR (Insecure Direct Object Reference) vulnerabilities
- [ ] Rate limiting on authentication endpoints

See `references/security.md` for the full OWASP Top 10 checklist.

## Evidence Required

- [ ] Checklist above completed: each item marked pass or N/A with reason
- [ ] No secrets in code: `grep -r "sk-\|password\s*=" --include="*.{ts,js,py}" .` shows clean
- [ ] Parameterized queries used: show the query code (no string concat)
- [ ] Auth checks present on new endpoints: show the middleware/guard
- [ ] `.env` in `.gitignore`: confirmed

**A blank checklist is not a review. Each item needs a pass or N/A.**

## Red Flags
- Storing secrets in code or config files committed to git
- Using `HTTP` instead of `HTTPS` for sensitive data
- `eval()` or string-concatenated SQL anywhere
