# Environment-Variable Drift Report Template

This document provides a repeatable template and procedure for recording environment-variable drift between approved baselines and a target environment. It covers the three configuration surfaces in this repository: **frontend**, **deployment**, and **indexer**.

## Purpose

Environment variables are defined in several places across the repository. Over time, a deployed or local environment can drift from the approved baseline (for example, a stale RPC URL, a missing contract ID, or an extra variable that was never reviewed). This template makes drift visible, reviewable, and auditable without exposing secrets.

Use this template when:

- Preparing a release or environment promotion.
- Auditing a deployed environment against the repository baseline.
- Investigating a configuration-related incident.
- Onboarding a new environment.

## Scope

| Surface | Baseline source(s) | Notes |
| --- | --- | --- |
| Frontend | `env/local.env`, `env/testnet.env` | `VITE_*` variables consumed by the frontend build. |
| Deployment | `.env.docker.example`, `deployment/config.testnet.json`, `deployment/config.mainnet.example.json` | Container and deployment configuration. |
| Indexer | `services/event-indexer/src/config.ts` | Variables read and validated by the event indexer. |

> **Assumption:** The baseline sources listed above are the approved references at the time of review. If a baseline file is added, renamed, or removed, update this table and the procedure below in the same change.

## Procedure

Follow these steps in order. Record the exact commands and outputs used as evidence.

1. **Identify the approved baseline source.**
   Confirm which baseline files apply to the target environment:
   - `env/local.env`
   - `env/testnet.env`
   - `.env.docker.example`
   - `deployment/config.testnet.json`
   - `deployment/config.mainnet.example.json`
   - `services/event-indexer/src/config.ts`

   Record the commit SHA or branch of the baseline used for the comparison.

2. **Collect observed values from the target environment.**
   Read the variables actually configured in the target environment (for example, the deployed container environment, CI secrets store, or local `.env`). Do **not** copy raw values into this report. Capture only variable names and a redacted or synthetic representation.

3. **Redact secrets and use synthetic placeholders.**
   Replace any secret, token, key, URL with embedded credentials, or personal data with a placeholder such as `<redacted>` or a clearly synthetic value (for example, `https://rpc.example.invalid`). Never paste real credentials, private keys, seed phrases, or KYC data into this report.

4. **Fill the drift table.**
   Add one row per variable. Use the columns defined below. Mark the drift status as one of:
   - `match` — observed value matches the approved baseline.
   - `drift` — observed value differs from the approved baseline.
   - `missing` — variable is in the baseline but absent from the target environment.
   - `extra` — variable is present in the target environment but not in any approved baseline.

5. **Review and record validation evidence.**
   Have a reviewer confirm the table, especially for security-, compliance-, or financially-sensitive variables. Record the validation commands used (see [Validation Evidence](#validation-evidence)) and note any environment limits (for example, network-dependent values that were not exercised).

## Drift Table

| Variable name | Surface (frontend/deployment/indexer) | Approved baseline (value or reference) | Observed value (redacted/synthetic) | Drift status (match/drift/missing/extra) | Owner | Review date | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `VITE_STELLAR_NETWORK` | frontend | `testnet` (see `env/testnet.env`) | `testnet` | match | frontend-team | 2025-01-15 | Example row. |
| `STELLAR_RPC_URL` | deployment | `https://rpc.example.invalid` (see `.env.docker.example`) | `https://rpc-staging.example.invalid` | drift | platform-team | 2025-01-15 | Example row. Observed value is synthetic; confirm intended RPC endpoint before promotion. |
| `CONTRACT_IDS` | indexer | `<redacted>` (see `services/event-indexer/src/config.ts`) | `<redacted>` | match | indexer-team | 2025-01-15 | Example row. Contract IDs redacted; compare against approved deployment manifest. |
| `EXAMPLE_EXTRA_VAR` | deployment | *(not in baseline)* | `<redacted>` | extra | platform-team | 2025-01-15 | Example row. Variable present in target but absent from approved baselines; confirm whether it should be removed or added to baseline. |

> The rows above are **examples** using synthetic values. Replace them with the variables relevant to your review. Keep the example rows only if they help reviewers understand the format.

## Secret-Handling Checklist

Before sharing or committing a completed drift report, confirm:

- [ ] No real secrets, API keys, tokens, private keys, or seed phrases appear anywhere in the report.
- [ ] No credentials are embedded in URLs (for example, `https://user:pass@host`).
- [ ] No personal data, KYC information, or real identities are included.
- [ ] All observed values are either `<redacted>` or clearly synthetic (for example, using `.invalid` domains or `example` placeholders).
- [ ] Contract IDs, addresses, and other identifiers are redacted unless they are already public and approved for disclosure.
- [ ] The report has been reviewed by a second contributor before sharing outside the team.

## Validation Evidence

Record the commands used to confirm variable names against the baseline sources. Example commands (run from the repository root):

```bash
# List variable names defined in the frontend baselines
grep -hoE '^[A-Z0-9_]+=' env/local.env env/testnet.env | sort -u

# List variable names in the deployment example
grep -hoE '^[A-Z0-9_]+=' .env.docker.example | sort -u

# Inspect deployment config keys
grep -oE '"[A-Z0-9_]+"' deployment/config.testnet.json deployment/config.mainnet.example.json | sort -u

# Inspect indexer config variable names
grep -oE '[A-Z0-9_]+' services/event-indexer/src/config.ts | sort -u
```

Record the actual output (or a summary) and the commit SHA used.

**Environment limits:** Network-dependent values (for example, live RPC endpoints, contract deployments, and indexer connectivity) were **not** exercised as part of this template. Confirm those values through the appropriate deployment or staging review before relying on them.

## Review Record

| Field | Value |
| --- | --- |
| Reviewer | *(name or team)* |
| Review date | *(YYYY-MM-DD)* |
| Baseline commit | *(SHA or branch)* |
| Target environment | *(e.g., staging, production)* |
| Validation commands run | *(reference the commands above and any additional checks)* |
| Environment limits | *(e.g., network-dependent values not exercised)* |
| Outcome | *(approved / approved with follow-ups / changes requested)* |

## Related Documents

- `README.md` — repository overview and setup.
- `env/local.env`, `env/testnet.env` — frontend environment baselines.
- `.env.docker.example` — deployment environment example.
- `deployment/config.testnet.json`, `deployment/config.mainnet.example.json` — deployment configuration.
- `services/event-indexer/src/config.ts` — indexer configuration source of truth.