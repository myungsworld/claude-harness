---
name: vuln-scan
description: "Four-dimensional vulnerability scan covering Injection, Auth, Data Exposure, and Dependencies. Use during the /harness/check security phase or for manual security reviews."
---

# Vuln Scan — Systematic Vulnerability Scanner

## Iron Law

Code that has not been scanned still has vulnerabilities waiting to be found.

## Process

### Step 0: Load Context

If `THREAT_MODEL.md` exists, load it — use the threat scenarios as scan targets.
If it does not exist, proceed with a full surface scan.

```bash
# Collect changed files (incremental scan)
git diff --name-only $(git merge-base HEAD origin/main)

# Or full scan
find . -type f \( -name "*.go" -o -name "*.ts" -o -name "*.js" -o -name "*.py" -o -name "*.rs" \) \
  | grep -v -E "node_modules|target|vendor|dist"
```

### Step 1: Define Scan Scope

Determine scan type:
- **Incremental**: changed files only via `git diff` — recommended for PRs and check phases
- **Full**: entire codebase — recommended for initial audits and pre-release reviews

### Step 2: Four-Dimensional Parallel Scan

Run all dimensions **simultaneously**.

#### Dimension 1: Injection Scan

```
eval(              exec(              system(
SQL string concat  format!.*query     raw_query
innerHTML          dangerouslySetInnerHTML
```

Also check domain-specific dynamic construction (the patterns above only catch
generic cases — business-logic injection is framework-agnostic):
```
# Dynamic URL / command / query construction from untrusted input
*.url.*+           fmt.Sprintf.*query   "SELECT.*"+
```

For each match: file, line number, 5 lines of surrounding context
- CRITICAL: `eval()`, `exec()`, direct SQL concatenation
- HIGH: DOM injection, dynamic URL construction
- MEDIUM: other potentially injectable patterns

#### Dimension 2: Auth & Secret Scan

```
password           secret             api_key
token              credential         private_key
Bearer             Authorization
AKIA|ASIA          # cloud access key ids
```

For each match:
- Hardcoded value vs. environment variable / secrets-manager reference
- Whether secrets appear in logs or error messages
- CRITICAL: hardcoded secrets, private key material, cloud key exposure
- HIGH: secrets printed to logs
- MEDIUM: weak session configuration

#### Dimension 3: Data Exposure Scan

```
console\.log.*token    println!.*secret    log\..*password
\.env                  DEBUG.*=.*true      stacktrace
err\.message           error\.response
```

Sensitive-data-in-logs patterns (generic PII / payment data):
```
# Card PAN (16 digits)
4[0-9]{15}|5[1-5][0-9]{14}|3[47][0-9]{13}
# Any government / national ID style identifiers, account numbers, emails in logs
log\..*card_number  log\..*account_no   log\..*ssn   log\..*email
```

- CRITICAL: card PAN, government IDs, or account numbers logged in plaintext
- HIGH: other PII logged in plaintext
- MEDIUM: verbose error messages, internal path exposure

> If the project is bound by a specific compliance regime (PCI-DSS, GDPR, HIPAA,
> a financial regulator, etc.), record that regime in the finding's
> `compliance_ref` field and keep the related findings at their mandated severity.

#### Dimension 4: Dependency Scan

```bash
# Go
govulncheck ./... 2>&1 || echo "⚠️ Not installed: go install golang.org/x/vuln/cmd/govulncheck@latest"

# Node
npm audit --json 2>&1 | jq '.metadata.vulnerabilities' 2>/dev/null || npm audit 2>&1

# Python
pip-audit 2>&1 || echo "⚠️ Not installed: pip install pip-audit"

# Rust
cargo audit 2>&1 || echo "⚠️ Not installed: cargo install cargo-audit"
```

For each CVE found:
- Advisory severity
- Whether a fixed version is available
- Whether the vulnerable code path is actually reachable

### Step 3: Validate Results

For each finding:
1. **Is the code path reachable?** `eval()` in dead code is INFO.
2. **Can an attacker control the input?** Trusted internal-only input lowers risk.
3. **Is a mitigation already in place?** A string pattern behind a parameterized query is a false positive.

Project compliance rule (only if the project declares one):
- Findings tied to a declared compliance regime keep their mandated severity
  regardless of other conditions. Record the regime in `compliance_ref`.

### Step 4: Generate Output

Write `VULN-FINDINGS.json`:

```json
{
  "scan_date": "ISO-8601",
  "scope": "incremental | full",
  "threat_model_ref": "THREAT_MODEL.md | null",
  "findings": [
    {
      "id": "V1",
      "dimension": "injection | auth | exposure | dependency",
      "severity": "CRITICAL | HIGH | MEDIUM | LOW | INFO",
      "file": "path/to/file",
      "line": 42,
      "pattern": "matched pattern",
      "description": "finding description",
      "validated": true,
      "false_positive": false,
      "reachable": true,
      "mitigated": false,
      "compliance_ref": "PCI-DSS | GDPR | null",
      "threat_scenario": "T1 | null",
      "remediation": "one-line fix hint"
    }
  ],
  "summary": {
    "total": 0,
    "critical": 0,
    "high": 0,
    "medium": 0,
    "low": 0,
    "false_positives": 0
  }
}
```

### Step 5: triage Integration

After producing findings:
**"Run `/harness/triage` to validate the results from an attacker's perspective."**

## Anti-Rationalization

| Excuse | Rebuttal | Correct Action |
|--------|----------|----------------|
| "Static scans have too many false positives" | Step 3 filters them out. Unfiltered results are better than missed vulnerabilities. | Scan first, then validate. Skipping the scan guarantees vulnerabilities. |
| "The framework prevents injection" | Frameworks only block generic injection. Business-logic injection is framework-agnostic. | Scan application-layer patterns too. |
| "Dependencies are already vetted" | Transitive dependencies are not. | Run a dependency scan every time go.sum / package-lock.json changes. |
| "It's new code, so there are no vulnerabilities" | New code has the most vulnerabilities. Old code has had time to be reviewed. | New code is the highest-priority scan target. |

## Evidence Required

- [ ] All four dimensions completed (injection, auth, exposure, dependency)
- [ ] Each finding validated: reachability, false-positive status, and severity confirmed
- [ ] `VULN-FINDINGS.json` written (including summary)
- [ ] If THREAT_MODEL.md exists: each threat scenario mapped to findings
- [ ] No CRITICAL/HIGH finding dismissed without explicit justification

## Red Flags

- Skipping the dependency scan because "it was just updated"
- Marking findings as false positives without validation
- Scanning only changed files when a full scan was requested
- Not verifying whether the code path is reachable
- Zero findings on a non-trivial codebase — scan is likely incomplete
