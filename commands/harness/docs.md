# /harness/docs — Project Documentation Manager

> **⚠️ Deprecated**: This command has seen 0 usage across all projects in the last 30 days. Scheduled for removal next quarter (2026-Q3) unless usage resumes. Use alcove MCP for document management instead.

Manages ADRs (Architecture Decision Records) and high-level architecture documents.

## Usage

```
/harness/docs adr "Migrate to Redis cluster"  # Generate and append a new ADR
/harness/docs arch                            # Update ARCHITECTURE.md based on recent changes
```

## Procedures

### `docs adr` (Architecture Decision Record)
1. **Analyze Context**: Understand the rationale for the change.
2. **Draft ADR**:
   - Title
   - Context / Problem
   - Considered Alternatives
   - Decision
   - Consequences
3. **Save**: Append to `DECISION.md` (or save as a new file in `docs/decisions/`).

### `docs arch` (Architecture Update)
1. Analyze changed files (e.g., `migrations/`, `internal/routes/`, `docker-compose`).
2. Update the system context, container diagrams, or flow descriptions in `ARCHITECTURE.md`.
3. Provide a diff for user confirmation before applying.
