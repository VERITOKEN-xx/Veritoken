# Veritoken Admin CLI Scripts

Bash scripts for common admin operations on deployed Veritoken contracts.

All scripts read contract IDs and network settings from `frontend/.env`. Set
`ADMIN_IDENTITY` in your shell (or rely on the default `alice`) to select which
`stellar` CLI identity signs each transaction.

```bash
export ADMIN_IDENTITY=my-operator-key
```

## Prerequisites

- [`stellar` CLI](https://developers.stellar.org/docs/tools/stellar-cli) installed and in `PATH`
- A funded identity on the target network
- `frontend/.env` populated (see `frontend/.env` for required keys)

## Common Behavior (all scripts)

| Aspect | Behavior |
|---|---|
| **Network** | Read from `VITE_STELLAR_NETWORK` in `frontend/.env`; defaults to `testnet` when unset. The resolved network is echoed at the start of each run. |
| **Identity** | Signing identity comes from `ADMIN_IDENTITY` (default `alice`). The identity must be funded on the target network and, for KYC scripts, registered as a verifier. |
| **Dry-run** | **Not supported.** No script currently accepts a `--dry-run` flag or environment toggle; every invocation submits a transaction. |
| **Confirmation** | **Not supported.** No script prompts for confirmation before submitting. Review the arguments and the [backup and rollback checklist](#admin-script-backup-and-rollback-checklist) before running. |
| **Output** | Scripts print the resolved network, the signing identity, and the transaction result (hash or error) to stdout/stderr. Exit code is non-zero on failure. |
| **Secrets** | Never commit `frontend/.env` or identity secret keys. Examples below use synthetic placeholders only. |

## Script Summary

| Script | Purpose | Contract | Arguments | Signs as |
|---|---|---|---|---|
| `add-blocklist.sh` | Block an address from sending/receiving | Compliance | `<address>` | `ADMIN_IDENTITY` |
| `remove-blocklist.sh` | Remove an address from the blocklist | Compliance | `<address>` | `ADMIN_IDENTITY` |
| `add-verifier.sh` | Grant KYC verifier privileges | KYC Registry | `<verifier_address>` | `ADMIN_IDENTITY` |
| `remove-verifier.sh` | Revoke KYC verifier privileges | KYC Registry | `<verifier_address>` | `ADMIN_IDENTITY` |
| `approve-kyc.sh` | Approve KYC for an investor | KYC Registry | `<subject_address> <tier> <expiry_timestamp> <jurisdiction>` | `ADMIN_IDENTITY` (must be a verifier) |
| `revoke-kyc.sh` | Revoke KYC approval | KYC Registry | `<subject_address>` | `ADMIN_IDENTITY` (must be a verifier) |
| `check-kyc.sh` | Query a KYC record (read-only) | KYC Registry | `<address>` | none (read-only) |
| `pause.sh` | Halt all transfers | Compliance | none | `ADMIN_IDENTITY` |
| `unpause.sh` | Resume transfers | Compliance | none | `ADMIN_IDENTITY` |
| `pauser.sh` | Manage the pauser role | Compliance | see script usage | `ADMIN_IDENTITY` |
| `set-rules.sh` | Replace the active compliance rule set | Compliance | `<max_transfer_amount> <min_holding_period_secs> <max_holders> <require_same_jurisdiction> <paused> <allowlist_mode>` | `ADMIN_IDENTITY` |

> **Note:** `check-kyc.sh` is read-only and does not submit a transaction. All
> other scripts submit a transaction and are subject to the network and
> identity settings above.

---

## KYC Registry

### `add-verifier.sh`

Register a new authorized KYC verifier.

```bash
bash scripts/admin/add-verifier.sh <verifier_address>
```

| Argument | Description |
|---|---|
| `verifier_address` | Stellar address to grant verifier privileges |

---

### `remove-verifier.sh`

Remove an authorized KYC verifier. Approvals the verifier already issued stay
active; read the
[Verifier-Key Revocation Runbook](../../docs/verifier-key-revocation.md) first.

```bash
bash scripts/admin/remove-verifier.sh <verifier_address>
```

| Argument | Description |
|---|---|
| `verifier_address` | Stellar address to remove from the verifier list |

---

### `approve-kyc.sh`

Approve KYC for an investor. The signing identity (`ADMIN_IDENTITY`) is passed
as the verifier, so it must be a registered verifier.

```bash
bash scripts/admin/approve-kyc.sh <subject_address> <tier> <expiry_timestamp> <jurisdiction>
```

| Argument | Description |
|---|---|
| `subject_address` | Investor address to approve |
| `tier` | KYC tier (0 = Basic, 1 = Accredited, 2 = Institutional) |
| `expiry_timestamp` | Unix timestamp for expiry; `0` = no expiry |
| `jurisdiction` | Two-letter country code (e.g. `US`, `DE`) |

**Example:**
```bash
bash scripts/admin/approve-kyc.sh GA... 1 1735689600 US
```

---

### `revoke-kyc.sh`

Revoke KYC approval for an investor. As with `approve-kyc.sh`, the signing
identity must be a registered verifier.

```bash
bash scripts/admin/revoke-kyc.sh <subject_address>
```

---

### `check-kyc.sh`

Query the full KYC record for an address.

```bash
bash scripts/admin/check-kyc.sh <address>
```

---

## Compliance Engine

### `set-rules.sh`

Replace the active compliance rule set.

```bash
bash scripts/admin/set-rules.sh \
  <max_transfer_amount> \
  <min_holding_period_secs> \
  <max_holders> \
  <require_same_jurisdiction> \
  <paused> \
  <allowlist_mode>
```

| Argument | Description |
|---|---|
| `max_transfer_amount` | Max tokens per transfer (0 = unlimited) |
| `min_holding_period_secs` | Min seconds before a holder can transfer (0 = none; max 31536000) |
| `max_holders` | Max distinct holders (0 = unlimited) |
| `require_same_jurisdiction` | `true` / `false` |
| `paused` | `true` / `false` |
| `allowlist_mode` | `true` = only allowlisted addresses may transfer; `false` = open |

**Example (open, no limits):**
```bash
bash scripts/admin/set-rules.sh 0 0 0 false false false
```

**Example (7-day hold, 500 holder cap, same-jurisdiction only):**
```bash
bash scripts/admin/set-rules.sh 0 604800 500 true false false
```

---

### `pause.sh`

Halt all transfers immediately.

```bash
bash scripts/admin/pause.sh
```

---

### `unpause.sh`

Resume transfers.

```bash
bash scripts/admin/unpause.sh
```

---

### `add-blocklist.sh`

Block an address from sending or receiving tokens.

```bash
bash scripts/admin/add-blocklist.sh <address>
```

---

### `remove-blocklist.sh`

Remove an address from the blocklist.

```bash
bash scripts/admin/remove-blocklist.sh <address>
```

---

## Admin Script Backup and Rollback Checklist

Admin scripts submit transactions immediately (no dry-run, no confirmation).
Before running any state-changing script, capture the current state so you can
roll back if the change is wrong.

### 1. Pre-change state capture

Record the following **before** running a script. Use synthetic or redacted
values in any notes you commit.

- [ ] **Network and identity** — confirm `VITE_STELLAR_NETWORK` and
      `ADMIN_IDENTITY` match the intended target. Echo them:
      ```bash
      echo "network=${VITE_STELLAR_NETWORK:-testnet} identity=${ADMIN_IDENTITY:-alice}"
      ```
- [ ] **Blocklist** — for `add-blocklist.sh` / `remove-blocklist.sh`, record
      whether the target address is currently blocked (query the compliance
      contract state before and after).
- [ ] **Rules** — for `set-rules.sh`, record the current rule set
      (`max_transfer_amount`, `min_holding_period_secs`, `max_holders`,
      `require_same_jurisdiction`, `paused`, `allowlist_mode`) so it can be
      re-applied verbatim.
- [ ] **KYC** — for `approve-kyc.sh` / `revoke-kyc.sh`, run
      `bash scripts/admin/check-kyc.sh <address>` and save the output (tier,
      expiry, jurisdiction, status).
- [ ] **Pause state** — for `pause.sh` / `unpause.sh`, record whether transfers
      are currently paused.
- [ ] **Roles** — for `add-verifier.sh` / `remove-verifier.sh` / `pauser.sh`,
      record the current verifier list and pauser role membership.

### 2. Rollback steps

- **Blocklist** — re-run the opposite script (`remove-blocklist.sh` to undo
  `add-blocklist.sh`, and vice versa) with the same address.
- **Rules** — re-run `set-rules.sh` with the previously recorded rule values.
- **KYC** — re-run `approve-kyc.sh` with the recorded tier, expiry, and
  jurisdiction, or `revoke-kyc.sh` to undo an approval.
- **Pause** — run `unpause.sh` to undo `pause.sh`, or `pause.sh` to undo
  `unpause.sh`.
- **Roles** — re-run `add-verifier.sh` / `remove-verifier.sh` / `pauser.sh` to
  restore the recorded membership.

### 3. Cross-references

- Emergency pause procedure: [Emergency Pause Drill](../../docs/emergency-pause-drill.md)
- Change record template: [Compliance Change Log Template](../../docs/compliance-change-log-template.md)
- Verifier revocation: [Verifier-Key Revocation Runbook](../../docs/verifier-key-revocation.md)

---

## Validation Evidence and Environment Limits

- **Validated locally:** script argument tables, command examples, and
  cross-references in this README were checked against the script sources in
  `scripts/admin/` and the linked docs under `docs/`.
- **Not validated here:** on-chain execution against a live network was not
  exercised in this documentation change; network-dependent behavior (transaction
  submission, contract state changes) is described from the script sources and
  should be confirmed on `testnet` before relying on it in production.
- **Environment limits:** examples use synthetic placeholders (e.g. `GA...`,
  `US`, `1735689600`) and contain no secrets, private keys, or personal data.
