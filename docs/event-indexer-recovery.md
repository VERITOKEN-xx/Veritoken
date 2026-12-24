# Event Indexer Recovery Checklist

Operational runbook for the Veritoken event indexer. Use this when the indexer is stalled, lagging, or suspected of missing events.

All examples use synthetic contract IDs and addresses. Replace them with values from your own environment before running any SQL.

> **Validation note:** The procedures in this document were reviewed against the source files listed below. Live RPC outage and recovery scenarios were **not** exercised end-to-end as part of writing this checklist. Treat the RPC failure/back-off section as a description of the implemented behavior, not as a verified drill.

## Source of truth

| Concern | File |
| --- | --- |
| Poll loop, RPC calls, back-off | `services/event-indexer/src/poller.ts` |
| Cursor read/write and event upsert queries | `services/event-indexer/src/db/queries.ts` |
| Migration runner | `services/event-indexer/src/db/migrate.ts` |
| Configuration and env vars | `services/event-indexer/src/config.ts` |
| Schema (cursors, events) | `services/event-indexer/migrations/001_initial_schema.sql` |
| Health and status routes | `services/event-indexer/src/api/routes.ts` |

If any of these files change, re-check this checklist before relying on it.

## How the indexer works (summary)

- **Cursor storage.** Progress is stored in the `cursors` table, one row per contract, keyed by `contract_id`, with the last processed paging token in `last_cursor`. There is no separate checkpoint file or in-memory-only state.
- **Duplicate handling.** Events are written with an upsert that uses `ON CONFLICT (paging_token) DO NOTHING`. Re-processing the same page is safe: existing rows are left untouched and no duplicate event rows are created. Cursor updates are idempotent — writing the same `last_cursor` value again is a no-op.
- **RPC failure / back-off.** When the RPC call fails, the poller logs the error and backs off before retrying rather than advancing the cursor. The cursor only moves forward after a page is successfully fetched and persisted, so a failed poll does not skip events.
- **Migration idempotency.** `migrate.ts` applies migrations in order and records applied migrations so re-running it on an already-migrated database is safe. `001_initial_schema.sql` uses `CREATE TABLE IF NOT EXISTS`-style guards, so a fresh start and a restart both converge to the same schema.

## Recovery checklist

Work through the steps in order. Stop at the first step that identifies the problem.

### 1. Confirm the indexer is actually stalled

1. Check the health endpoint:

   ```bash
   curl -s http://localhost:<PORT>/health
   ```

   Confirm the process reports healthy and note the reported cursor/lag values, if present.

2. Check the logs for the poller. Look for repeated RPC errors, back-off messages, or a cursor that has not advanced across several poll intervals.

3. Compare the cursor in the database with the chain head (see step 4) to confirm real lag rather than a quiet period with no new events.

### 2. Confirm RPC availability

1. Verify the configured RPC URL is reachable and responding (use the same endpoint the indexer is configured with in `config.ts` / environment).
2. If the RPC is down or rate-limiting, fix or fail over the RPC first. **Do not reset the cursor while the RPC is unavailable** — the indexer cannot make progress and a reset only adds risk.
3. Once the RPC is healthy, watch the logs to see whether the indexer resumes on its own. In most cases it will, because the cursor was never advanced past the failed page.

### 3. Decide: resume vs. cursor reset

- **Resume (default).** If the RPC is healthy and the cursor is advancing again, no action is needed. The back-off and idempotent upsert design means a transient outage self-heals.
- **Cursor reset.** Only reset when you have evidence the cursor is wrong — for example, it points past events that were never persisted, or it is stuck on a value the RPC no longer serves. Resetting replays from an earlier point; duplicate handling makes this safe, but it costs RPC calls and time.

Record *why* you chose a reset before doing it.

### 4. Inspect the cursor row

Use synthetic values below; substitute your real `contract_id`.

```sql
-- Inspect current cursor for a contract
SELECT contract_id, last_cursor, updated_at
FROM cursors
WHERE contract_id = 'CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABSC4';
```

Note the current `last_cursor` before changing anything. Save it somewhere outside the database so you can restore it if needed.

### 5. Reset the cursor (only if step 3 said to)

Reset to a known-good earlier paging token, or to the start if you intend a full replay. Prefer resetting to a specific earlier token over clearing the row.

```sql
-- Reset cursor to an earlier known-good paging token
UPDATE cursors
SET last_cursor = '0000000000000000000',
    updated_at = NOW()
WHERE contract_id = 'CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABSC4';
```

If the row does not exist yet (fresh contract), insert it instead:

```sql
INSERT INTO cursors (contract_id, last_cursor)
VALUES ('CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABSC4', '0000000000000000000')
ON CONFLICT (contract_id) DO NOTHING;
```

Restart or let the indexer pick up the new cursor on its next poll. Watch the logs to confirm it begins replaying from the reset point.

### 6. Replay procedure

1. With the cursor reset, the indexer replays events from the reset point forward.
2. Monitor logs and the `/health` endpoint until the cursor catches up to the chain head.
3. Because events are upserted with `ON CONFLICT (paging_token) DO NOTHING`, replayed events that already exist are skipped and new ones are inserted. No manual deduplication is required.
4. If replay is very large, expect it to take time and RPC quota; consider resetting to a closer known-good token instead of the very beginning.

### 7. Verify no duplicates were introduced

```sql
-- Should return zero rows: any paging_token appearing more than once
SELECT paging_token, COUNT(*) AS n
FROM events
GROUP BY paging_token
HAVING COUNT(*) > 1;
```

A non-empty result indicates a schema or constraint problem, not normal replay behavior — investigate before proceeding.

### 8. Post-recovery consistency checks

1. **Cursor sanity:** confirm `last_cursor` is advancing and is not ahead of the chain head.

   ```sql
   SELECT contract_id, last_cursor, updated_at
   FROM cursors
   WHERE contract_id = 'CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABSC4';
   ```

2. **Event count sanity:** spot-check that recent events exist and are ordered by paging token.

   ```sql
   SELECT COUNT(*) AS total_events,
          MIN(paging_token) AS first_token,
          MAX(paging_token) AS last_token
   FROM events
   WHERE contract_id = 'CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABSC4';
   ```

3. **Health endpoint:** confirm `/health` reports healthy and lag is decreasing or zero.

4. **Logs:** confirm no new RPC errors or back-off loops after recovery.

5. **Migration state:** if you restarted the service, confirm migrations did not re-apply unexpectedly (the migration runner is idempotent, but check logs for errors).

## Rollback

If a reset made things worse, restore the `last_cursor` value you saved in step 4:

```sql
UPDATE cursors
SET last_cursor = '<saved value>',
    updated_at = NOW()
WHERE contract_id = 'CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABSC4';
```

## Assumptions and limits

- Paging token format and ordering are assumed to match what the RPC returns; the examples use placeholder tokens.
- The exact back-off interval and retry count are defined in `poller.ts` and `config.ts`; this checklist does not hard-code them because they are configuration-dependent.
- Live RPC outage/recovery was not exercised when this checklist was written. Re-verify the RPC section against your deployment before relying on it in an incident.
- No secrets, private keys, or real contract IDs appear in this document.