# Event Indexer Retention Policy

This document defines the retention policy for data stored by the Veritoken event indexer (`services/event-indexer`). It covers the four persisted tables, the classification of stored records, retention durations, archival and deletion procedures, and access controls.

The policy is intentionally conservative: it describes the current schema and access behavior as implemented, and records the operational rules that maintainers should follow when handling indexer data. Any change to retention durations, deletion rules, or access controls should be reviewed by a maintainer familiar with compliance and security workflows before being applied.

## Scope

- Service: `services/event-indexer`
- Schema: `services/event-indexer/migrations/001_initial_schema.sql`
- Configuration: `services/event-indexer/src/config.ts`
- Query layer: `services/event-indexer/src/db/queries.ts`
- HTTP surface: `services/event-indexer/src/api/routes.ts`

This document does not cover on-chain data, frontend caches, or SDK-side storage. Those components are governed by their own documentation.

## Stored Tables

The indexer persists four tables. Column names below match `001_initial_schema.sql`.

### `cursors`

Tracks the last processed block per chain/contract so the indexer can resume after restarts.

| Column | Purpose |
| --- | --- |
| `id` | Primary key |
| `chain_id` | Chain identifier |
| `contract_address` | Indexed contract address |
| `last_block` | Last successfully processed block number |
| `updated_at` | Timestamp of the last cursor update |

### `events`

Normalized on-chain events captured by the indexer.

| Column | Purpose |
| --- | --- |
| `id` | Primary key |
| `chain_id` | Chain identifier |
| `contract_address` | Emitting contract address |
| `block_number` | Block number of the event |
| `transaction_hash` | Transaction hash |
| `log_index` | Log index within the transaction |
| `event_name` | Normalized event name |
| `payload` | JSON payload of decoded event data |
| `created_at` | Timestamp when the row was inserted |

### `compliance_violations`

Records of compliance rule violations detected while processing events.

| Column | Purpose |
| --- | --- |
| `id` | Primary key |
| `event_id` | Reference to the originating `events` row |
| `rule` | Identifier of the violated rule |
| `severity` | Severity label assigned by the rule |
| `details` | JSON details describing the violation |
| `created_at` | Timestamp when the violation was recorded |

### `kyc_changes`

Audit trail of KYC status changes observed by the indexer.

| Column | Purpose |
| --- | --- |
| `id` | Primary key |
| `subject` | Identifier of the subject whose KYC status changed |
| `previous_status` | Prior KYC status |
| `new_status` | New KYC status |
| `event_id` | Reference to the originating `events` row |
| `created_at` | Timestamp when the change was recorded |

> Note: Column names above reflect the current migration. If the migration changes, update this table before merging.

## Event Classes

Every stored row belongs to one of the following classes. The class determines retention, archival, and deletion behavior.

| Class | Tables | Description |
| --- | --- | --- |
| Operational state | `cursors` | Mutable state required for the indexer to resume. Not an audit record. |
| Event history | `events` | Normalized on-chain events used for queries and downstream processing. |
| Compliance records | `compliance_violations` | Violations detected by compliance rules. Treated as audit-grade. |
| KYC audit records | `kyc_changes` | KYC status transitions. Treated as audit-grade. |

## Retention Durations

The durations below are the policy targets. They are not enforced automatically by the indexer; enforcement is an operator procedure described in the next section.

| Class | Retention | Notes |
| --- | --- | --- |
| Operational state (`cursors`) | Retained while the indexer is active | Deleted only when a chain/contract is decommissioned. |
| Event history (`events`) | 90 days | Older rows are eligible for archival and deletion. |
| Compliance records (`compliance_violations`) | 365 days | Retained longer than raw events for audit purposes. |
| KYC audit records (`kyc_changes`) | 365 days | Retained longer than raw events for audit purposes. |

Retention durations are measured from `created_at` unless noted otherwise. Durations are policy targets and may be adjusted by a maintainer after review; any change must be reflected in this document and in the operational runbook.

## Archival Procedure

Archival is an operator procedure. The indexer does not currently ship an archival command, so archival is performed against the database using the same credentials the indexer uses.

1. Confirm the target window. For example, to archive `events` older than 90 days:

   ```sql
   SELECT count(*) FROM events WHERE created_at < now() - interval '90 days';
   ```

2. Export the rows to the archival store using the operator's standard export tooling. Use a read-only connection where possible. Do not include secrets or credentials in exported files.

3. Verify the export row count matches the count from step 1.

4. Only after verification, proceed to deletion (see below).

Archival destinations are outside the scope of this repository. Operators should record the destination, export timestamp, and row count in their change log.

## Deletion Rules

Deletion is irreversible. Follow these rules:

- **`cursors`**: Delete a row only when the corresponding chain/contract is decommissioned. Do not delete cursors to "reset" the indexer; use the indexer's own reindex procedure instead.
- **`events`**: Delete rows older than the retention window only after archival has been verified. Deleting `events` rows that are referenced by `compliance_violations` or `kyc_changes` will break those references; delete dependent rows first or retain the referenced `events` rows.
- **`compliance_violations`**: Delete rows older than the retention window only after archival has been verified.
- **`kyc_changes`**: Delete rows older than the retention window only after archival has been verified.

Example deletion for `events` older than 90 days, after archival verification:

```sql
DELETE FROM events
WHERE created_at < now() - interval '90 days'
  AND id NOT IN (
    SELECT event_id FROM compliance_violations WHERE event_id IS NOT NULL
    UNION
    SELECT event_id FROM kyc_changes WHERE event_id IS NOT NULL
  );
```

Run deletions inside a transaction and record the affected row count.

## Access Controls

Access to indexer data is governed by the database credentials configured for the service. The indexer itself does not implement per-row access control.

- **Database credentials**: Configured via environment variables read in `src/config.ts`. Do not commit credentials to the repository. Use synthetic or placeholder values in examples.
- **HTTP API**: Routes in `src/api/routes.ts` expose read access to indexed data. Treat the API as internal unless a maintainer has explicitly reviewed and documented public exposure.
- **Compliance and KYC tables**: `compliance_violations` and `kyc_changes` contain audit-grade data. Access should be limited to operators and reviewers with a documented need. Do not expose these tables through public endpoints.
- **Exports**: Archival exports must be stored in access-controlled locations and must not contain secrets, private keys, or unnecessary personal data.

## Validation

Before merging changes to this document or to the indexer schema, run the indexer unit tests:

```bash
cd services/event-indexer
npm test
```

If the package uses a different script name, check `services/event-indexer/package.json` and use the test script defined there.

Environment limits: the unit tests do not require a live database or network access. They do not exercise archival or deletion procedures, which are operator-run against a real database and must be validated separately in a staging environment.

## Review Checklist

- [ ] Table and column names match `001_initial_schema.sql`.
- [ ] Environment variable names match `src/config.ts`.
- [ ] Query behavior described here matches `src/db/queries.ts`.
- [ ] API behavior described here matches `src/api/routes.ts`.
- [ ] Retention durations and deletion rules have been reviewed by a maintainer familiar with compliance and security workflows.
- [ ] No secrets, private keys, or personal data appear in examples.
- [ ] Validation command has been run and the result recorded in the pull request.

## Change Log

- Initial version: documents the four stored tables, event classes, retention durations, archival and deletion procedures, access controls, and validation steps for the event indexer.