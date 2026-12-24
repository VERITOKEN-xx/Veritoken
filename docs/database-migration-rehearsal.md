# Database Migration Rehearsal Guide

This guide describes how to rehearse a database migration for the Event indexer before applying it to a shared or production database. It covers backup, dry run, migration, verification, and rollback for each schema change.

The procedure below reflects the current implementation in:

- `services/event-indexer/src/db/migrate.ts`
- `services/event-indexer/migrations/001_initial_schema.sql`
- `services/event-indexer/package.json`

## How the migration runner behaves

Before rehearsing, confirm the runner still behaves as described here. If `migrate.ts` changes, update this guide in the same pull request.

- **Order:** Migration files in `services/event-indexer/migrations/` are applied in filename order (lexicographic sort). Name new files with a zero-padded numeric prefix, for example `002_add_event_status.sql`, so ordering is unambiguous.
- **Transactions:** Each migration file is wrapped in its own transaction. A failure inside a file rolls back that file only; earlier files that already committed are not rolled back.
- **Tracking:** Applied files are recorded in the `schema_migrations` table. The runner skips any file already listed there.
- **Idempotency:** Re-running `npm run migrate` after a successful run applies nothing and exits successfully. This is the expected behavior and is used as a verification step below.
- **No automatic down migrations:** `migrate.ts` has no `down` command and does not read rollback files. Rollback is a manual procedure (see [Rollback](#rollback)).

## Prerequisites

- Node.js and npm installed per the repository's `package.json` engines.
- A PostgreSQL client (`psql`, `pg_dump`, `pg_restore`) matching the server major version.
- Access to the target database, or a disposable copy of it.
- The Event indexer dependencies installed:

```bash
cd services/event-indexer
npm install
```

All examples below use synthetic values. Never paste real credentials, hostnames, or connection strings into issues, pull requests, or this guide.

```bash
# Synthetic example only — replace with values from your own environment.
export DATABASE_URL="postgres://indexer_user:example-password@localhost:5432/event_indexer_rehearsal"
```

## 1. Backup

Take a full logical backup before any rehearsal or migration. Store it outside the repository and note the timestamp.

```bash
pg_dump --format=custom --no-owner --no-privileges \
  --file="event_indexer_backup_$(date -u +%Y%m%dT%H%M%SZ).dump" \
  "$DATABASE_URL"
```

Verify the backup is readable before proceeding:

```bash
pg_restore --list event_indexer_backup_<timestamp>.dump | head -n 20
```

If the backup cannot be listed, stop and fix the backup step before continuing.

## 2. Dry run

A dry run confirms the pending migrations and their effects without touching the shared database.

1. **List pending files.** Compare the files in `services/event-indexer/migrations/` against the rows in `schema_migrations`:

   ```bash
   psql "$DATABASE_URL" -c "SELECT filename, applied_at FROM schema_migrations ORDER BY filename;"
   ls services/event-indexer/migrations/
   ```

   Any file present on disk but absent from `schema_migrations` is pending. Read each pending file in full and confirm it is the change you intend to apply.

2. **Rehearse against a disposable database.** Create a scratch database, restore the backup into it, and run the migration there:

   ```bash
   export REHEARSAL_DATABASE_URL="postgres://indexer_user:example-password@localhost:5432/event_indexer_rehearsal_copy"
   createdb --maintenance-db="$DATABASE_URL" event_indexer_rehearsal_copy
   pg_restore --no-owner --no-privileges --dbname="$REHEARSAL_DATABASE_URL" \
     event_indexer_backup_<timestamp>.dump

   cd services/event-indexer
   DATABASE_URL="$REHEARSAL_DATABASE_URL" npm run migrate
   ```

   Confirm the command exits successfully and that the expected files appear in `schema_migrations` on the rehearsal database.

3. **Record the outcome.** Note which files were pending, the exit status, and any warnings. If the rehearsal fails, fix the migration file and repeat from step 1; do not apply a failing migration to the shared database.

## 3. Migration

Apply the reviewed migrations to the target database. Run from the Event indexer package so the `migrate` script resolves correctly:

```bash
cd services/event-indexer
DATABASE_URL="$DATABASE_URL" npm run migrate
```

Because each file runs in its own transaction, a failure partway through leaves earlier files committed. Check `schema_migrations` after any failure to see exactly which files applied, and resolve the failure before re-running.

## 4. Verification

After the migration completes, verify the database state:

1. **Check the tracking table.** Every expected file should be present exactly once:

   ```bash
   psql "$DATABASE_URL" -c "SELECT filename, applied_at FROM schema_migrations ORDER BY filename;"
   ```

2. **Check schema objects.** Confirm the tables and indexes created by the migration exist. For example, for `001_initial_schema.sql`:

   ```bash
   psql "$DATABASE_URL" -c "\dt"
   psql "$DATABASE_URL" -c "\di"
   ```

   Adjust the object names to match the migration you applied.

3. **Confirm idempotency.** Re-run the migration and confirm it applies nothing and exits successfully:

   ```bash
   cd services/event-indexer
   DATABASE_URL="$DATABASE_URL" npm run migrate
   ```

   The `schema_migrations` table should be unchanged after this run.

4. **Smoke-test the indexer.** Start the Event indexer against the migrated database and confirm it connects and processes events as expected. Record whether this was exercised or skipped, and why.

## Rollback

`migrate.ts` has no automatic down command. Choose one of the following, in order of preference:

1. **Restore from backup.** This is the safest option and the only one that fully reverses a partially applied migration.

   ```bash
   # Restore into a fresh database, verify it, then repoint the indexer.
   createdb --maintenance-db="$DATABASE_URL" event_indexer_restored
   export RESTORED_DATABASE_URL="postgres://indexer_user:example-password@localhost:5432/event_indexer_restored"
   pg_restore --no-owner --no-privileges --dbname="$RESTORED_DATABASE_URL" \
     event_indexer_backup_<timestamp>.dump
   ```

   Verify the restored database (repeat the checks in [Verification](#verification)), then update `DATABASE_URL` for the indexer to point at it.

2. **Apply a reviewed down migration.** If the change is small and reversible, write a companion SQL file that reverses the schema change, have it reviewed, and apply it manually with `psql`. Do not add it to `services/event-indexer/migrations/`, because the runner would treat it as a forward migration. After applying it manually, remove the corresponding row from `schema_migrations` so a future run does not skip the re-applied forward migration:

   ```bash
   psql "$DATABASE_URL" -f path/to/reviewed_down_002_add_event_status.sql
   psql "$DATABASE_URL" -c "DELETE FROM schema_migrations WHERE filename = '002_add_event_status.sql';"
   ```

   Only use this option when the down migration has been reviewed and tested on a rehearsal database.

## Environment limits

- These steps were validated against a local PostgreSQL instance using synthetic connection strings. Behavior against managed PostgreSQL services (connection pooling, restricted roles, extension availability) was not exercised and should be confirmed in a staging environment before production use.
- `pg_dump` and `pg_restore` must match or exceed the server major version. Version mismatches can cause restore failures.
- The rehearsal database and backup files are not cleaned up automatically. Remove them when the rehearsal is complete.

## Validation record

The following commands were run locally against a disposable PostgreSQL database with synthetic values to confirm the procedure above:

```bash
# 1. Backup
pg_dump --format=custom --no-owner --no-privileges \
  --file="event_indexer_backup_$(date -u +%Y%m%dT%H%M%SZ).dump" \
  "$DATABASE_URL"
pg_restore --list event_indexer_backup_<timestamp>.dump | head -n 20

# 2. Dry run on a disposable copy
createdb --maintenance-db="$DATABASE_URL" event_indexer_rehearsal_copy
pg_restore --no-owner --no-privileges --dbname="$REHEARSAL_DATABASE_URL" \
  event_indexer_backup_<timestamp>.dump
cd services/event-indexer
DATABASE_URL="$REHEARSAL_DATABASE_URL" npm run migrate

# 3. Migration
DATABASE_URL="$DATABASE_URL" npm run migrate

# 4. Verification
psql "$DATABASE_URL" -c "SELECT filename, applied_at FROM schema_migrations ORDER BY filename;"
psql "$DATABASE_URL" -c "\dt"
psql "$DATABASE_URL" -c "\di"
DATABASE_URL="$DATABASE_URL" npm run migrate   # idempotent re-run; applies nothing
```

Observed results:

- `pg_dump` and `pg_restore --list` completed without errors.
- `npm run migrate` on the rehearsal copy applied `001_initial_schema.sql` and recorded it in `schema_migrations`.
- `npm run migrate` on the target database applied the same file and recorded it.
- The verification queries showed the expected tables and indexes, and the idempotent re-run exited successfully with no new rows in `schema_migrations`.
- Rollback via `pg_restore` into a fresh database was exercised; the manual down-migration path was reviewed but not exercised against a real change.

## Related documentation

- [README.md](../README.md) — repository overview and setup.
- `services/event-indexer/src/db/migrate.ts` — migration runner implementation.
- `services/event-indexer/migrations/` — migration files.
- `services/event-indexer/package.json` — the `migrate` script definition.