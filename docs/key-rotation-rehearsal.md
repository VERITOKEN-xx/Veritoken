# Key-Rotation Rehearsal Guide

This guide is a repeatable rehearsal of
[Admin Key Rotation](incident-response.md#2-admin-key-rotation) in the
Incident Response Runbook, and of a planned KYC **verifier** key rotation. It
covers preparation, rotation, verification, communication, and rollback, and
says which evidence to keep.

The runbook is the procedure for a **real** rotation. This guide is for
**practicing** it, so the team finds missing keys, wrong arguments, and
contract-specific differences before a key is actually at risk.

If a key may already be compromised, do not rehearse: follow the runbook. For a
compromised **verifier** key, use the
[Compromised-Verifier Response Drill](compromised-verifier-drill.md) to
practice and the [Verifier-Key Revocation Runbook](verifier-key-revocation.md#b-compromised-key)
to respond.

---

## Where to run a rehearsal

| Level | Environment | Network calls | Purpose |
|---|---|---|---|
| 1. Local rehearsal | Your machine | None | Confirm the handover behavior with the unit tests and walk through the steps as a tabletop exercise |
| 2. Live rehearsal | Testnet, or a local standalone network ([Docker environment](docker-environment.md)) | Yes | Run the full rotation with real identities, the CLI, and the Admin frontend, then roll it back |
| 3. Mainnet | Production | Yes | **Do not rehearse on mainnet.** A mainnet rotation is a real change of control: follow the runbook, with the approvals your organization requires. |

Level 1 rehearsal commands (no network, no funded identity):

```bash
cargo test -p kyc-registry --features testutils admin
cargo test -p rwa-token --features testutils admin
cargo test -p kyc-registry --features testutils verifier
```

These run the existing handover and verifier tests, for example
`test_two_step_admin_transfer`, `test_propose_existing_admin_fails`,
`test_remove_last_admin_panics`, `test_remove_admin_self_removal`,
`test_propose_admin_rejects_current_admin`, `test_accept_admin_no_pending`,
`test_propose_admin_second_call_emits_pending_admin_cleared`,
`test_remove_verifier`, and `test_verifier_cannot_approve_after_removal`.

---

## How the handover behaves

Read this before you rehearse. Every contract uses a two-step handover:
the current admin calls `propose_admin`, then the new key calls
`accept_admin`. The details differ per contract.

| Contract | `propose_admin` arguments | What `accept_admin` does | Admin getter | Event on accept |
|---|---|---|---|---|
| `compliance-engine` | `--new_admin` | Replaces the admin | None | `admin_set` `(old_admin, new_admin)` |
| `invoice-token`, `property-token`, `carbon-credit-token` | `--new_admin` | Replaces the admin | None | `admin_set` `(old_admin, new_admin)` |
| `kyc-registry` | `--caller --new_admin` | **Adds** the new admin to the admin list. The old admin stays until `remove_admin`. | `get_admins` | `admin_add` `new_admin` |
| `rwa-token` | `--caller --new_admin --nonce` (from `admin_nonce`) | Replaces the admin | None | `adm_set` `(old_admin, new_admin, nonce)` |

Behaviors that matter for rollback, from `contracts/*/src/lib.rs` and
`contracts/token-helpers/src/lib.rs`:

- **No contract has a "cancel proposal" call.** A pending proposal stays until
  it is accepted or overwritten by another `propose_admin`.
- On `compliance-engine` and the three asset tokens that use `token-helpers`,
  a second `propose_admin` silently overwrites the pending address. Proposing
  the **current** admin is allowed; accepting it changes nothing.
- On `kyc-registry`, proposing an address that is already an admin fails with
  `AdminAlreadyExists` (`12`). `remove_admin` refuses to remove the last admin
  (`EmptyAdminList`, `7`).
- On `rwa-token`, proposing the current admin fails with `AlreadyAdmin` (`33`),
  and every `propose_admin` consumes the admin nonce. A second proposal emits a
  pending-admin-cleared event before the new `adm_prop` event.
- `accept_admin` with nothing pending fails: `NoPendingAdmin` (`32`) on
  `rwa-token`, and a `no pending admin` panic on the other contracts.
- `kyc-registry` verifiers are separate from admins. Rotating the registry
  admin does not change the verifier list, and rotating a verifier does not
  change any existing KYC record (see
  [behavior 1](verifier-key-revocation.md#how-the-registry-behaves)).

Error codes are explained in the [error-code catalog](contract-error-catalog.md).

---

## Participants

At least **two people** are required: the person who holds the old key must not
be the only person who confirms that the new key works.

| Role | Responsibility | Can be combined with |
|---|---|---|
| Rehearsal lead | Announces the window, runs the checklist, declares the end | Scribe |
| Outgoing key holder | Holds the current admin (or verifier) identity; signs `propose_admin` and, for rollback, the old side of the handover | No other role |
| Incoming key holder | Holds the new identity; signs `accept_admin` and the post-rotation checks | No other role |
| Verifier | Independently reads contract state and events and confirms each step | Communications owner |
| Compliance owner | Approves the rehearsal and the rollback decision | Rehearsal lead |
| Communications owner | Drafts (does not send) the operator and holder notices | Verifier |
| Scribe | Fills in the [rehearsal record](#rehearsal-record-template) and stores evidence | Rehearsal lead |

If an admin sits behind a multisig or custody service, include every required
signer and time how long it takes to collect their signatures.

---

## Setup

The shell variables follow the
[Incident Response Runbook prerequisites](incident-response.md#prerequisites).
Add the incoming identity:

```bash
export NEW_ADMIN_KEY=<new-admin-identity>          # Stellar CLI identity of the incoming key
export ADMIN_ADDR="$(stellar keys address "$ADMIN_KEY")"
export NEW_ADMIN_ADDR="$(stellar keys address "$NEW_ADMIN_KEY")"
```

Use synthetic, testnet-only identities. Never paste a secret key or seed phrase
into a ticket, chat, or the rehearsal record; record identities by public
address or CLI alias only.

---

## Part A — Admin key rotation

### A1. Preparation (T-1 day to T-15 min)

- [ ] Compliance owner approves the rehearsal and its window.
- [ ] Contract IDs are taken from the deployment manifest, not from memory.
- [ ] The incoming identity exists in the Stellar CLI and is funded on the
      rehearsal network (`bash scripts/setup-identity.sh` creates and funds a
      testnet identity).
- [ ] Every place that will need the new key is listed: `ADMIN_IDENTITY` for
      [`scripts/admin/`](../scripts/admin/README.md), `ADMIN_KEY` in operator
      shells, CI secrets, the custody or multisig configuration, and the wallet
      used for the Admin frontend.
- [ ] On `rwa-token`, list every role holder, so you know whether the old
      address also holds a role:

```bash
for ROLE in governance compliance liquidity registry; do
  stellar contract invoke --id "$RWA_ID" --source "$ADMIN_KEY" --network "$NETWORK" \
    -- get_role_holder --role "$ROLE"
done
```

- [ ] Verifier records the baseline:

```bash
stellar contract invoke --id "$KYC_ID" --source "$ADMIN_KEY" --network "$NETWORK" -- get_admins
stellar contract invoke --id "$KYC_ID" --source "$ADMIN_KEY" --network "$NETWORK" -- verifier_list_pub
stellar contract invoke --id "$RWA_ID" --source "$ADMIN_KEY" --network "$NETWORK" -- admin_nonce
stellar contract invoke --id "$CE_ID" --source "$ADMIN_KEY" --network "$NETWORK" -- get_rules
```

Skip `rwa-token` steps if it is not deployed (it is disabled in
`deployment/config.testnet.json` by default).

### A2. Rotation (T0)

1. **T0.** Rehearsal lead declares "rotation rehearsal start" and records the time.
2. Outgoing key holder proposes the new admin on each contract. Use the
   per-contract commands in
   [Role Separation → Handover procedure](role-separation.md#handover-procedure),
   or:

   ```bash
   # (writes) compliance-engine and the token-helpers asset tokens
   for CONTRACT_ID in "$CE_ID" "$INVOICE_ID" "$PROPERTY_ID" "$CARBON_ID"; do
     stellar contract invoke --id "$CONTRACT_ID" --source "$ADMIN_KEY" --network "$NETWORK" \
       -- propose_admin --new_admin "$NEW_ADMIN_ADDR"
   done

   # (writes) kyc-registry
   stellar contract invoke --id "$KYC_ID" --source "$ADMIN_KEY" --network "$NETWORK" \
     -- propose_admin --caller "$ADMIN_ADDR" --new_admin "$NEW_ADMIN_ADDR"

   # (writes) rwa-token, with the nonce read in A1
   stellar contract invoke --id "$RWA_ID" --source "$ADMIN_KEY" --network "$NETWORK" \
     -- propose_admin --caller "$ADMIN_ADDR" --new_admin "$NEW_ADMIN_ADDR" --nonce <NONCE>
   ```

   Record each transaction hash and the `proposed` (`adm_prop` on `rwa-token`)
   event.
3. Incoming key holder accepts on each contract:

   ```bash
   # (writes)
   for CONTRACT_ID in "$CE_ID" "$INVOICE_ID" "$PROPERTY_ID" "$CARBON_ID" "$RWA_ID" "$KYC_ID"; do
     stellar contract invoke --id "$CONTRACT_ID" --source "$NEW_ADMIN_KEY" --network "$NETWORK" \
       -- accept_admin
   done
   ```

   Record each transaction hash.
4. **Do not remove the old `kyc-registry` admin yet.** Leaving it in place
   until A3 passes is what makes the registry rotation easy to roll back.

### A3. Verification

The verifier runs every check, signing reads with the **new** identity where
the table says so.

| # | Check | Command or method | Pass condition |
|---|---|---|---|
| 1 | Handover event on every single-admin contract | Transaction events of each `accept_admin` | `admin_set` (`adm_set` on `rwa-token`) with `(old_admin, new_admin)` equal to `($ADMIN_ADDR, $NEW_ADMIN_ADDR)` |
| 2 | New key is a registry admin | `get_admins` | Contains `$NEW_ADMIN_ADDR` |
| 3 | New key can act | Simulate an admin-only call signed by `$NEW_ADMIN_KEY`, for example `pause` on `$CE_ID` with `--send=no`, so nothing is submitted | Simulation succeeds |
| 4 | Old key cannot act on single-admin contracts | The same `--send=no` call signed by `$ADMIN_KEY` | Fails authorization |
| 5 | Verifier list unchanged | `verifier_list_pub` | Same as the baseline |
| 6 | Compliance rules unchanged | `get_rules` | Same as the baseline |
| 7 | `rwa-token` roles | `get_role_holder` for each role | Same as the baseline, unless the plan was to move a role off the old address |
| 8 | Tooling switched | `ADMIN_IDENTITY`, CI secret, custody configuration, Admin frontend wallet | All point at the new key |

When every check passes, remove the old `kyc-registry` admin, and confirm
`get_admins` no longer lists it:

```bash
# (writes)
stellar contract invoke --id "$KYC_ID" --source "$NEW_ADMIN_KEY" --network "$NETWORK" \
  -- remove_admin --caller "$NEW_ADMIN_ADDR" --admin_to_remove "$ADMIN_ADDR"
```

If the old address held an `rwa-token` role and the plan says to move it, the
new admin reassigns it with `assign_role` (it takes a fresh `admin_nonce`).

### A4. Rollback

Practice the rollback that matches the point where the rotation stopped.

| Stopped at | Situation | Rollback |
|---|---|---|
| After A2 step 2, before accept | A proposal is pending; the old key is still admin everywhere | No cancel call exists. On `compliance-engine` and the token-helpers asset tokens, the old key proposes **itself** (`--new_admin "$ADMIN_ADDR"`) so that the pending address is harmless. On `kyc-registry` and `rwa-token` that is rejected; propose a different identity the team controls instead, and record it. |
| After some, not all, accepts | Contracts disagree about who is admin | Finish the rotation forward if the new key is healthy. Otherwise roll back each rotated contract as in the next row. |
| After accept, old key still safe | The new key is admin; the old key is not compromised | Reverse the handover: the **new** key proposes `$ADMIN_ADDR`, the **old** key accepts. On `kyc-registry`, if the old admin was not removed yet, the new key removes **itself** with `remove_admin`. |
| After accept, new key lost | Nobody holds the new key | On `kyc-registry`, the old admin, if still listed, removes the lost address. On `rwa-token`, a configured recovery committee can replace the admin (`configure_recovery`; see [Role Separation](role-separation.md)). The other contracts have **no recovery path**: they need the [snapshot-and-redeploy procedure](incident-response.md#4-contract-upgrade-process). This is why A3 must pass before the old admin is removed. |

The live rehearsal ends with a full rollback to the original key, followed by
A3 checks 2–6 against the **old** identity, so the rehearsal network is left as
it started.

### A5. Communication

- Operators: tell everyone who runs `scripts/admin/` or the Admin frontend
  which identity to use from now on, and when the old one stops working.
- Holders: an admin rotation does not change balances or KYC records. A
  planned rotation usually needs no holder notice. If the rotation is part of
  an incident, use the [customer-facing incident update template](incident-update-template.md).
- On testnet, draft but do not send these messages.

---

## Part B — Verifier key rotation (planned)

Use this when a KYC verifier key is being replaced on schedule and is **not**
compromised. It follows
[Verifier-Key Revocation → Planned retirement](verifier-key-revocation.md#a-planned-retirement).

```bash
export VERIFIER=G...OLD_VERIFIER                 # synthetic
export NEW_VERIFIER_KEY=<new-verifier-identity>
export NEW_VERIFIER_ADDR="$(stellar keys address "$NEW_VERIFIER_KEY")"
```

1. **Preparation.** Record `verifier_list_pub` and, for the old verifier,
   page through `get_subjects_by_verifier --start 0 --limit 50` (and onward)
   to count its subjects. Pick two synthetic test subjects.
2. **Add the new verifier first**, so there is never a moment with no active
   verifier:

   ```bash
   # (writes) uses ADMIN_IDENTITY and frontend/.env; see scripts/admin/README.md
   bash scripts/admin/add-verifier.sh "$NEW_VERIFIER_ADDR"
   ```

   Record the transaction hash and the `add_vrf` event.
3. **Prove the new key works.** The new verifier approves one synthetic test
   subject with `approve` (see
   [Incident Response §3 Step 4](incident-response.md#step-4--re-verify-legitimate-subjects)
   for the arguments), then `get_record --addr <subject>` shows it as the
   `verifier`.
4. **Remove the old verifier:**

   ```bash
   # (writes)
   bash scripts/admin/remove-verifier.sh "$VERIFIER"
   ```

   `remove_verifier` emits no event; record the transaction hash.
5. **Verify.**
   - `verifier_list_pub` contains `$NEW_VERIFIER_ADDR` and not `$VERIFIER`.
   - A simulated `approve` signed by the old key fails with `NotVerifier` (`2`).
   - Existing approvals issued by the old verifier are still `Approved`
     (`get_kyc_state` on the second test subject). This is expected.
   - **Do not** run `revoke_all_by_verifier` for a planned rotation.
6. **Rollback.** Re-add the old verifier with `add-verifier.sh` and remove the
   new one. Neither step changes any KYC record.
7. **Communication.** Tell the KYC operations team which key now signs
   approvals and renewals. Holders need no notice: their records are unchanged.

---

## Evidence to retain

Store rehearsal evidence with the deployment's operational records, outside
this repository. Keep:

- The completed [rehearsal record](#rehearsal-record-template).
- Transaction hashes for every `propose_admin`, `accept_admin`,
  `remove_admin`, `add_verifier`, and `remove_verifier`, including rollback
  transactions.
- The `admin_set` / `adm_set` / `admin_add` / `add_vrf` events.
- Baseline and post-rehearsal outputs of `get_admins`, `verifier_list_pub`,
  `admin_nonce`, `get_rules`, and `get_role_holder`.
- The failed old-key simulation output.
- Timestamps for T0, each accept, verification complete, rollback complete,
  and rehearsal end.
- Findings and their owners.

Do **not** keep secret keys, seed phrases, wallet exports, or real holder
names.

---

## Rehearsal record template

```markdown
### Key-rotation rehearsal <REHEARSAL-ID>

| Field | Value |
|---|---|
| Rehearsal ID | |
| Level | Local rehearsal / Testnet / Standalone |
| Scope | Admin (contracts: ...) / Verifier |
| Rehearsal lead | |
| Outgoing key (public address) | |
| Incoming key (public address) | |
| Verifier | |
| Compliance owner | |
| T0 declared (UTC) | |
| Propose transaction hashes | |
| Accept transaction hashes | |
| Verification checks 1–8 (Part A) or step 5 (Part B) | Pass / Fail (list failures) |
| Old KYC admin removed (tx hash) | |
| Rollback path practiced | |
| Rollback transaction hashes | |
| State restored to baseline | Yes / No (list differences) |
| Tooling updated (scripts, CI, custody, frontend wallet) | |
| Findings and owners | |
| Next rehearsal due | |
```

---

## Validation record

| Item | Value |
|---|---|
| Handover table | Derived from `propose_admin`, `accept_admin`, `add_admin`, `remove_admin`, and `get_admins` in `contracts/kyc-registry/src/lib.rs`; `propose_admin`, `accept_admin`, and `admin_nonce` in `contracts/rwa-token/src/lib.rs`; `propose_admin` / `accept_admin` in `contracts/compliance-engine/src/lib.rs` and `contracts/token-helpers/src/lib.rs` |
| Error codes | Checked against [contract-error-catalog.md](contract-error-catalog.md) |
| Verifier steps | Checked against `add_verifier`, `remove_verifier`, and `verifier_list_pub` in `contracts/kyc-registry/src/lib.rs`, and `scripts/admin/add-verifier.sh` / `remove-verifier.sh` |
| Level 1 commands | Listed for the rehearsal; **not run** when this guide was written. Record the result of the first run here. |
| Network behavior | **Not exercised.** No testnet or mainnet rotation was performed for this guide; record the first live rehearsal using the template above. |

**Assumptions.**

- Contract IDs come from the deployment manifest written by
  `scripts/deploy.sh` (see [deployment automation](deployment-automation.md)).
- All contracts share one admin key, as in the default deployment (see
  [Role Separation](role-separation.md)). If yours do not, run Part A once per
  admin key.
- Rehearsal frequency is set by the deployment's compliance owner; this guide
  does not prescribe one.

**Review:** security and compliance wording needs maintainer review before this
guide is used to plan a production rotation.
