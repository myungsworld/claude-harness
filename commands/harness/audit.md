# /harness/audit — Harness Compliance & Governance

Checks standard compliance, security reports, and dependency health.

## Usage

```
/harness/audit               # Standard compliance check (project structure)
/harness/audit --deps        # Dependency vulnerability/license check
/harness/audit --logs        # View recent audit summary logs
/harness/audit --report      # Generate SOC2/ISO27001 compliance report
```

## Procedures

### 1. Standard Audit
Executes `scripts/audit.sh` against the current project. Ensures `lefthook`, `.gitleaks.toml`, and `.claude` hooks are correctly applied.

### 2. Dependency Audit (`--deps`)
Uses the `deps-audit` skill to scan `go.mod`, `package.json`, `requirements.txt`, or `Cargo.toml`.
Checks for known CVEs, unapproved licenses, and outdated core libraries.

### 3. Log Summary (`--logs`)
Summarizes `~/.claude/audit-logs/*.jsonl` for recent `PostToolUse` incidents to detect anomalies.

### 4. Compliance Report (`--report`)
Compiles a consolidated report covering Data Privacy (PII), Access Control, Secrets Management, and AI Usage (for SOC2/ISO27001).
