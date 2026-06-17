---
name: deps-audit
description: Scan dependency vulnerabilities, licenses, and staleness via govulncheck/npm audit/cargo audit/pip-audit.
context: fork
allowed-tools: Bash Read Glob Grep
model: haiku
effort: medium
argument-hint: "[--security | --outdated | --license]"
disable-model-invocation: true
---

# Dependency Audit

## Project Detection

```!
ls go.mod package.json Cargo.toml pyproject.toml requirements.txt 2>/dev/null || echo "No manifest found"
```

## Execution

### Go
```bash
govulncheck ./... 2>&1 || echo "⚠️ govulncheck not installed: go install golang.org/x/vuln/cmd/govulncheck@latest"
go list -m -u all 2>&1 | grep '\[' | head -20
```

### Node
```bash
npm audit --json 2>&1 | jq '{vulnerabilities: .metadata.vulnerabilities}' 2>/dev/null || npm audit 2>&1
npm outdated --json 2>&1 | jq 'to_entries[:15][] | "\(.key): \(.value.current) → \(.value.latest)"' 2>/dev/null || npm outdated 2>&1
```

### Python
```bash
pip-audit 2>&1 || echo "⚠️ pip-audit not installed: pip install pip-audit"
pip list --outdated 2>&1 | head -20
```

### Rust
```bash
cargo audit 2>&1 || echo "⚠️ cargo-audit not installed: cargo install cargo-audit"
cargo outdated 2>&1 || echo "⚠️ cargo-outdated not installed: cargo install cargo-outdated"
```

## Result Format

1. **🔴 CRITICAL/HIGH** — immediate update commands
2. **🟡 License concerns** — flag GPL/AGPL commercial restrictions
3. **📊 Updatable deps** — propose DECISION.md ADR for MAJOR updates
4. **✅ Summary** — total deps, vuln count, verdict

Include tool installation instructions if a required tool is missing.
