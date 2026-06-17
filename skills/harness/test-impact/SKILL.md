---
context: fork
allowed-tools: Bash Read Glob Grep
model: sonnet
effort: high
---

# test-impact — Test Impact Analysis

Identifies tests affected by changed code and their execution priority.

## Dynamic Context

Changed files:
!command git diff --name-only HEAD~1 2>/dev/null || git diff --name-only --cached

Project type:
!command ls go.mod Cargo.toml package.json pyproject.toml setup.py 2>/dev/null | head -1

## Procedure

`$ARGUMENTS`: restrict scope to specified file/package.

### 1. Classify Changed Files

- **Source**: business logic → run related tests
- **Test**: tests changed → run those tests
- **Config/infra**: config/Dockerfile/CI → may need full run
- **Docs**: no tests required

### 2. Dependency Tracing

#### Go
```bash
grep -rl "\"${MODULE_PATH}/${CHANGED_PKG}\"" --include="*.go" .
```

#### Node
```bash
grep -rl "from ['\"].*${CHANGED_FILE}" --include="*.ts" --include="*.js" .
```

#### Python
```bash
grep -rl "from ${CHANGED_MODULE}\|import ${CHANGED_MODULE}" --include="*.py" .
```

#### Rust
```bash
grep -rl "use.*${CHANGED_CRATE}" --include="*.rs" .
```

### 3. Test Mapping

- Go: `*_test.go` (same package)
- Node: `*.test.ts`, `*.spec.ts`, `__tests__/`
- Python: `tests/test_*.py`, `*_test.py`
- Rust: `#[cfg(test)]` (same file), `tests/`

### 4. Output Format

```markdown
## 🎯 Test Impact Analysis

### Change Summary
- Source files: {N} changed
- Directly affected: {N} tests
- Indirectly affected: {N} tests

### Execution Priority

#### P0 — Run Immediately (Direct)
| Test | Reason | Est. Time |
|------|--------|-----------|
| {test_file} | Source directly changed | ~{N}s |

#### P1 — Recommended (Dependency Impact)
| Test | Reason | Est. Time |
|------|--------|-----------|
| {test_file} | Imports {changed_file} | ~{N}s |

#### P2 — Optional (Indirect)
| Test | Reason |
|------|--------|
| {test_file} | Potential config impact |

### Run Commands
{Language-specific selective test commands}

### Critical-Path Note
{Security-sensitive or business-critical tests force-promoted to P0}
```

## Rules

- Security-sensitive or business-critical tests → unconditionally P0
- Changed files with no tests → emit "⚠️ No tests found" warning + guide to `/harness/test-gen`
- Use `affected-packages.sh` to extract affected packages
