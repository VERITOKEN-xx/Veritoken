# Release Rollback Announcement Template

Use this template when a release must be rolled back (or partially rolled back) and an announcement needs to be shared with users, integrators, and maintainers. Copy the template into the relevant release issue, incident record, or announcement channel, fill in every field, and remove any sections that do not apply.

> **Note:** All values in this template are placeholders. Replace them with the actual release details before publishing. Do not include secrets, private keys, seed phrases, or personal/KYC data in announcements.

---

## Announcement Summary

| Field | Value |
| --- | --- |
| Announcement ID | `RB-YYYYMMDD-01` |
| Status | `Draft` / `Scheduled` / `In Progress` / `Completed` / `Cancelled` |
| Severity | `Low` / `Medium` / `High` / `Critical` |
| Owner | `@release-owner` (name or team handle) |
| Reviewer | `@release-reviewer` (subject-matter reviewer) |
| Created (UTC) | `YYYY-MM-DDTHH:MM:SSZ` |
| Last updated (UTC) | `YYYY-MM-DDTHH:MM:SSZ` |

## Affected Versions

List every release version impacted by the rollback, including the version being rolled back to.

| Component | Rolled-back version | Target (restored) version | Notes |
| --- | --- | --- | --- |
| Contracts | `vX.Y.Z` | `vX.Y.Z` | e.g., `Veritoken` package version |
| Frontend | `vX.Y.Z` | `vX.Y.Z` | e.g., web app build tag |
| SDK | `vX.Y.Z` | `vX.Y.Z` | e.g., `@veritoken/sdk` version |
| Scripts / Tooling | `vX.Y.Z` | `vX.Y.Z` | e.g., deployment scripts |

## Contract IDs

List the deployed contract identifiers affected by the rollback. Use synthetic or redacted identifiers in public announcements.

| Contract | Network | Contract ID / Address | Action |
| --- | --- | --- | --- |
| `Veritoken` | `testnet` | `0x0000000000000000000000000000000000000000` | Paused / Reverted / Unchanged |
| `VeritokenRegistry` | `testnet` | `0x0000000000000000000000000000000000000000` | Paused / Reverted / Unchanged |

> Replace placeholder addresses with the actual contract IDs from the deployment record. Never publish private keys or admin credentials.

## Frontend Impact

Describe the user-visible impact on the frontend application.

- **Affected surfaces:** e.g., token transfer form, balance display, transaction history.
- **User-visible behavior:** e.g., "Transfers are temporarily disabled while the rollback completes."
- **Required user action:** e.g., "No action required" or "Refresh the page after the rollback completes."
- **Estimated downtime:** e.g., `15 minutes`.

## SDK Impact

Describe the impact on SDK consumers and integrators.

- **Breaking changes:** e.g., "None" or list method signatures affected.
- **Recommended version:** e.g., pin to `@veritoken/sdk@vX.Y.Z`.
- **Migration steps:** e.g., "No migration required" or link to migration guide.
- **Deprecation notices:** e.g., "Methods introduced in `vX.Y.Z` are unavailable until restored."

## Recovery Time

| Milestone | Target (UTC) | Actual (UTC) | Status |
| --- | --- | --- | --- |
| Rollback initiated | `YYYY-MM-DDTHH:MM:SSZ` | `YYYY-MM-DDTHH:MM:SSZ` | `Pending` |
| Contracts restored | `YYYY-MM-DDTHH:MM:SSZ` | `YYYY-MM-DDTHH:MM:SSZ` | `Pending` |
| Frontend restored | `YYYY-MM-DDTHH:MM:SSZ` | `YYYY-MM-DDTHH:MM:SSZ` | `Pending` |
| SDK republished | `YYYY-MM-DDTHH:MM:SSZ` | `YYYY-MM-DDTHH:MM:SSZ` | `Pending` |
| Announcement resolved | `YYYY-MM-DDTHH:MM:SSZ` | `YYYY-MM-DDTHH:MM:SSZ` | `Pending` |

- **Total estimated recovery time:** e.g., `30 minutes`.
- **Rollback window:** e.g., `YYYY-MM-DDTHH:MM:SSZ` to `YYYY-MM-DDTHH:MM:SSZ`.

## Owner and Contacts

| Role | Handle | Responsibility |
| --- | --- | --- |
| Rollback owner | `@release-owner` | Coordinates rollback and announcement |
| Technical reviewer | `@release-reviewer` | Verifies contract and SDK details |
| Communications lead | `@comms-lead` | Publishes announcement to channels |
| On-call engineer | `@oncall` | Monitors systems during rollback |

## Communication Channels

List where the announcement is published and where users can follow updates.

| Channel | Audience | Link / Location | Published (UTC) |
| --- | --- | --- | --- |
| GitHub Release | Maintainers, integrators | `https://github.com/<org>/<repo>/releases/tag/vX.Y.Z` | `YYYY-MM-DDTHH:MM:SSZ` |
| Repository README notice | Contributors | `README.md` | `YYYY-MM-DDTHH:MM:SSZ` |
| Status page | End users | `https://status.example.com` | `YYYY-MM-DDTHH:MM:SSZ` |
| Discord / Community | Users, integrators | `#announcements` | `YYYY-MM-DDTHH:MM:SSZ` |
| Email / Newsletter | Subscribers | Mailing list | `YYYY-MM-DDTHH:MM:SSZ` |

## Reason for Rollback

Provide a concise, non-sensitive summary of why the rollback is necessary.

- **Summary:** e.g., "A regression in `vX.Y.Z` caused transfer validation to reject valid requests."
- **Root cause (if known):** e.g., "Incorrect boundary check in validation logic."
- **Related issue / PR:** e.g., `#0000`.
- **Mitigation:** e.g., "Reverted to `vX.Y.Z-1` and paused affected contracts."

> Do not include exploit details, private keys, or personal data. Coordinate security-sensitive wording with a subject-matter reviewer before publishing.

## Validation Record

Record the checks performed before publishing the announcement.

| Check | Command / Procedure | Result | Environment | Notes |
| --- | --- | --- | --- | --- |
| Versions match release tags | `git tag --list 'v*'` | `Pass` / `Fail` | Local | Confirm rolled-back and target versions exist |
| Contract IDs match deployment record | Compare against `deployments/<network>.json` | `Pass` / `Fail` | Local | Use synthetic IDs in public copy |
| Frontend impact reviewed | Manual review of affected surfaces | `Pass` / `Fail` | Staging | Confirm user-visible behavior |
| SDK impact reviewed | `npm view @veritoken/sdk versions` | `Pass` / `Fail` | Local | Confirm published versions |
| Links resolve | Manual link check | `Pass` / `Fail` | Local | Verify all channel URLs |
| No secrets or personal data | Manual review | `Pass` / `Fail` | Local | Confirm placeholders only |
| Subject-matter review | Reviewer sign-off | `Pass` / `Fail` | N/A | Compliance/security wording confirmed |

- **Validation date (UTC):** `YYYY-MM-DDTHH:MM:SSZ`
- **Validated by:** `@release-owner`
- **Environment limits:** e.g., "Network-dependent checks were not exercised; status page link verified manually."

## Post-Rollback Follow-up

- [ ] Confirm all affected components are restored to the target version.
- [ ] Verify contracts are unpaused and behaving as expected.
- [ ] Publish a resolution update to all communication channels.
- [ ] Update the release notes and changelog.
- [ ] File a follow-up issue for the root cause and prevention.
- [ ] Archive this announcement in the release record.

---

## Assumptions

- Placeholder values (`vX.Y.Z`, `0x000...`, `@release-owner`, `YYYY-MM-DDTHH:MM:SSZ`) are replaced with real values before publishing.
- Contract IDs are sourced from the repository deployment records; public announcements use redacted or synthetic identifiers where appropriate.
- Recovery times are estimates and updated as milestones complete.
- This template follows the structure of `docs/compliance-change-log-template.md` and repository documentation conventions.