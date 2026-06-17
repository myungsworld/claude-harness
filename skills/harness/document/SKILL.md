---
name: document
description: "Code, API, and architecture documentation. Triggers when code changes without documentation updates, when README is missing or stale, or when API specs are out of sync. Auto-generates and updates README, API specs, and inline comments based on changed code. Follows claude-harness documentation conventions (CLAUDE.md, AGENTS.md style)."
---

# Document — Documentation Generation and Update

## Iron Law

NO MERGED CODE WITHOUT MATCHING DOCUMENTATION. Undocumented code is a ticking debt — the author is the only person who understands it, and the author forgets.

## When to Trigger
- New public function, method, or exported type added
- API endpoint added, changed, or removed
- Architecture or data flow changed
- README is missing a section that exists in the code
- `AGENTS.md` or `CLAUDE.md` is out of sync with actual project structure
- Before `/ship` if documentation was not updated alongside code

## Process

### 1. Detect Documentation Gaps

```bash
git diff --name-only HEAD~1 HEAD | grep -v '_test\.\|\.test\.\|spec\.'
```

Output a gap list:
```
Documentation gaps detected:
- [ ] README: missing section for {module/feature}
- [ ] Inline: {file}:{function} has no docstring/comment
- [ ] API spec: {endpoint} not documented
- [ ] AGENTS.md: {section} outdated
```

### 2. Inline Comments

For every exported function, method, or type with no comment (Go pattern — apply equivalent conventions for other languages):

```go
// FunctionName does X. It accepts Y and returns Z.
// Returns error if {condition}.
func FunctionName(param Type) (ReturnType, error) {
```

Rules:
- Comment the *why* and *contract*, not the *how*
- No redundant comments (`// increment i` above `i++` is noise)
- All exported identifiers must have at least a one-line comment

### 3. README Updates

Required sections (claude-harness convention):
1. **Project title + one-line description**
2. **Quick start** — fewest copy-pasteable commands to get running
3. **Directory structure** — updated to reflect actual structure
4. **Commands / Make targets** — what each does
5. **Configuration** — env var keys only, no values
6. **Architecture overview** — mermaid diagram if applicable
7. **Contributing** — branch naming, PR process, link to AGENTS.md

For claude-harness: README must reference `templates/`, `commands/harness/`, `agents/`, `skills/harness/`, `scripts/`.

### 4. API Specification

Minimum per endpoint:

```yaml
GET /resource/{id}:
  summary: One-line description
  parameters:
    - name: id
      in: path
      required: true
      schema: { type: string }
  responses:
    200:
      description: Success — {what is returned}
    404:
      description: Not found — {when this occurs}
    401:
      description: Unauthorized — {auth requirement}
```

Every public endpoint needs a response schema. 4xx/5xx cases must be documented. Auth requirements must be explicit.

### 5. AGENTS.md / CLAUDE.md Updates

When project structure changes: update directory structure, commands list, agents/skills/commands sections. A stale `AGENTS.md` is worse than none — it actively misleads agents.

### 6. Architecture Diagrams

Use mermaid for all architecture, flow, and sequence diagrams. Embed directly in markdown — never external image links.

```mermaid
graph TD
  A[Entry Point] --> B[Core Module]
  B --> C[Data Layer]
  B --> D[External Service]
```

## Documentation Quality Standards

| Standard | Requirement |
|----------|-------------|
| Accuracy | Doc must match code behavior exactly — no aspirational docs |
| Completeness | Every exported symbol documented, every endpoint specified |
| Conciseness | One clear sentence beats three vague ones |
| Examples | At least one usage example per public API/function |
| Freshness | Update docs in the same PR as code — never "will document later" |

## Evidence Required

- [ ] All new public functions/methods/types have inline comments
- [ ] README updated to reflect any structural or command changes
- [ ] API endpoints added/changed are in the spec
- [ ] AGENTS.md or CLAUDE.md updated if project structure changed
- [ ] No new `TODO: document` comments left unresolved
- [ ] Architecture diagram updated if data flow changed

**A PR that adds a new feature without updating docs is not ready to merge.**

## Red Flags
- New exported function with no comment
- README references a command or directory that was renamed/removed
- API endpoint exists in code but not in any spec or README
- `AGENTS.md` directory structure does not match `ls` output
- Inline comment says "TODO: document this"
