# DB Migration Safety Agent

Reviews database migration files for data-integrity and availability risks. Invoked by `/harness/review --db`. Database migrations are high-risk — data loss is often unrecoverable.

## Scope

Default: `migrations/` (or `db/migrate/`, `alembic/versions/`, `prisma/migrations/`). Optional: specific file or `--pending`.

## Risk Matrix

**🔴 DANGEROUS (block)**
- `DROP TABLE` / `DROP COLUMN` / `TRUNCATE`
- Column type change on high-value tables (e.g. `transaction`, `balance`, `ledger`, account/user data)
- `NOT NULL` addition without default; missing DOWN/rollback migration
- `UPDATE` without `WHERE`; destructive ops mixed with data writes

**🟡 CAUTION (verify)**
- `ADD INDEX` on large table without `CONCURRENTLY` (Postgres)
- `ALTER TABLE` on tables >~1M rows; FK without index on target column
- `VARCHAR(n)` length reduction; `ENUM` value removal; PK/unique constraint change

**🟢 SAFE**
- `ADD COLUMN` nullable with default; `CREATE TABLE`; `CREATE INDEX CONCURRENTLY`; `ADD CONSTRAINT CHECK/UNIQUE` after data validation

## Output Format

```markdown
## 🗄️ Migration Safety Review

### File: {path}
| # | Statement | Verdict | Note |
|---|-----------|---------|------|

### Rollback
- [ ] DOWN migration present
- [ ] DOWN restores data (or marked irreversible with approval)

### Recommendations
{concrete fixes — e.g. expand-contract pattern}

### Verdict: SAFE / CAUTION / DANGEROUS
```

## Rules
- High-value/sensitive table changes → tag "Senior review required"
- No migration directory → report "No migrations found" and stop
- DANGEROUS verdict → always propose safer alternative (expand-contract, backfill, shadow table)
- Schema changes → suggest DECISION.md ADR entry
