---
name: threat-model
description: "Trust boundary and attack surface analysis. Use when modifying authentication, data-handling, or infrastructure code, or when a security architecture review is needed."
---

# Threat Model — Attack Surface Analysis

## Iron Law

Every system has an attack surface. An attack surface you have not identified is an attack surface you have not defended.

## Process

### Step 0: Define Scope

Load `SPEC-*.md` or the list of changed files (`git diff origin/main...HEAD --name-only`) to determine the analysis scope.

Identify the security-relevant context:
- Data flows handling sensitive data (`payment/`, `billing/`, `user/`, `pii/`) → include third-party and processor boundaries
- Authentication and authorization (`auth/`, `*middleware*`) → include token and session boundaries
- Infrastructure (`terraform/`, `k8s/`, `*.tf`) → include region, network, and endpoint boundaries

### Step 1: Identify Trust Boundaries

Four common boundary types:

| # | Boundary Type | Example |
|---|---------------|---------|
| 1 | **External → System** | Public API calls, webhook callbacks, third-party response ingestion |
| 2 | **System → Third party** | Outbound calls to processors / partners (often regulated or restricted) |
| 3 | **Service to Service** | api ↔ worker ↔ adapter calls within the system |
| 4 | **Internal → Data store** | Access to sensitive tables (accounts, transactions, ledger, user data) |

For each boundary, document:
- Direction of data flow
- Whether input validation exists (yes/no/partial)
- Whether authentication is required (yes/no)
- Whether transport encryption is in place (yes/no)

### Step 2: Enumerate Threat Actors

| Actor | Motivation | Capability | Primary Target |
|-------|-----------|------------|----------------|
| Anonymous outsider | Reconnaissance, data harvesting | Low | Public API endpoints |
| Authenticated user/tenant | Privilege escalation, unauthorized data access | Medium | Other tenants' data (IDOR), business-logic abuse |
| Malicious insider | Data exfiltration | High | Sensitive data, audit/ledger records |
| Compromised third party | Supply chain attack | Variable | Response forgery, data poisoning |
| Compromised dependency | Supply chain attack | Variable | Build and deployment pipeline |

### Step 3: Generate Threat Scenarios

For each trust boundary × threat actor combination:

1. **Attack vector**: How the boundary can be crossed maliciously
2. **Impact**: Assets compromised (CIA triad — Confidentiality, Integrity, Availability)
3. **Likelihood**: High/Medium/Low (based on exposure surface and complexity)
4. **Existing controls**: Current defensive measures in place
5. **Gaps**: What is missing or insufficient

> If the project declares a compliance regime (PCI-DSS, GDPR, HIPAA, a financial
> regulator, etc.), apply its fixed-severity rules here — e.g. exposure of the
> data classes it protects is automatically CRITICAL, and integrity violations of
> money/ledger data are automatically HIGH or above. With no declared regime,
> rate scenarios on impact and likelihood alone.

### Step 4: Produce Output

Write `THREAT_MODEL.md`:

```markdown
# Threat Model — {project}

## Scope
- Subject of analysis: {changed files or entire codebase}
- Exclusions: {none or explicitly stated exclusions}
- Analysis date: {ISO date}

## Trust Boundaries
| # | Boundary | Direction | Validation | Auth | Encryption |
|---|----------|-----------|------------|------|------------|
| 1 | ... | ... | ... | ... | ... |

## Threat Scenarios
| ID | Boundary | Actor | Vector | Impact | Likelihood | Controls | Gaps |
|----|----------|-------|--------|--------|------------|----------|------|
| T1 | ... | ... | ... | ... | ... | Partial | ... |

## Priority Response List
1. [CRITICAL] {highest-risk gap}
2. [HIGH] {next gap}
3. [MEDIUM] {remaining gaps}

## Assumptions
- {List all assumptions made during the analysis}
```

### Step 5: Link to vuln-scan

After completing the threat model:
**"Run `/harness/vuln-scan` to validate the threat scenarios against the codebase."**

## Anti-Rationalization

| Excuse | Rebuttal | Correct Action |
|--------|----------|----------------|
| "There are no externally exposed components" | Internal trust boundaries are also attack surfaces. Lateral movement starts from within. | Model internal boundaries with the same rigor. |
| "This project is too small for this" | Small projects get compromised too. Scale the model to match the codebase. | This takes 10 minutes. Incident response takes months. |
| "We already have a threat model" | Threat models expire. Every code change can invalidate prior assumptions. | Update the model on every significant change. |
| "The framework handles security" | Frameworks do not model business-logic threats. | Add application-layer threats for your domain logic. |

## Evidence Required

- [ ] All trust boundaries in the codebase identified
- [ ] At least 2 threat scenarios per boundary
- [ ] Each scenario includes impact, likelihood, and gap assessment
- [ ] Priority response list sorted by risk level
- [ ] Assumptions explicitly stated (no hidden assumptions)

## Red Flags

- Skipping a boundary because it is "internal"
- Listing only one threat scenario per boundary
- Marking all scenarios as "already mitigated" without evidence
- No assumptions section (assumptions do not disappear — they just get hidden)
- A threat model that does not reference actual code paths
