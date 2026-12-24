# Compromised-Verifier Response Drill

This guide is a repeatable rehearsal of
[Compromised Verifier Response](incident-response.md#3-compromised-verifier-response)
in the Incident Response Runbook. It covers detection, revocation, holder
impact, evidence preservation, and recovery verification, using synthetic
verifiers and holders on a non-production network.

The drill does not replace the procedure. Every revocation step below points
at the [Verifier-Key Revocation Runbook, part B](verifier-key-revocation.md#b-compromised-key),
which is the source of truth for commands and registry behavior. Read its
[How the registry behaves](verifier-key-revocation.md#how-the-registry-behaves)
table before the drill; this guide refers to those behaviors by number.

> **Compliance note.** Whether a holder approved by a compromised verifier may
> keep trading, or must be re-verified, is a compliance decision. The drill
> practices carrying out that decision on-chain. It does not make it.

---

## Where to run a drill

| Level | Environment | Network calls | Purpose |
|---|---|---|---|
| 1. Local rehearsal | Your machine | None | Confirm the registry behaviors with the unit tests and walk through the steps as a tabletop exercise |
| 2. Live drill | Testnet, or a local standalone network ([Docker environment](docker-environment.md)) | Yes | Run detection, revocation, and recovery against a seeded scenario with real identities |
| 3. Mainnet | Production | Yes | **Do not run this drill on mainnet.** It revokes holders' KYC approvals, which blocks their transfers. |

Level 1 rehearsal commands (no network, no funded identity):

```bash
cargo test -p kyc-registry --features testutils verifier
cargo test -p kyc-registry --features testutils revoke
```

These include the tests that pin behaviors 1–6, for example
`test_remove_verifier_leaves_existing_approvals_active`,
`test_revoke_all_by_verifier_works_after_verifier_removed`,
`test_revoke_all_by_verifier_never_reaches_subjects_past_cap`, and
`test_revoke_all_by_verifier_revokes_subject_reapproved_by_other_verifier`.

---

## Participants

| Role | Responsibility | Can be combined with |
|---|---|---|
| Drill lead | Seeds the scenario, starts the clock, injects the "compromise" signal, declares the end | Scribe |
| Registry admin | Holds a `kyc-registry` admin identity; runs `remove_verifier` and `revoke_all_by_verifier` | No other role |
| Trusted verifier | Holds a verifier identity that is **not** the compromised one; runs `revoke_batch` and the re-approvals | No other role |
| Investigator | Reads the verifier log and lifecycle history and classifies each subject | Communications owner |
| Compliance owner | Chooses bulk or selective revocation, approves re-approvals and the resume decision | Drill lead |
| Communications owner | Drafts (does not send) the holder notices from the [incident update template](incident-update-template.md) | Investigator |
| Scribe | Fills in the [drill record](#drill-record-template) and preserves evidence | Drill lead |

The registry admin and the trusted verifier must be different identities:
`revoke` and `revoke_batch` need a registered verifier (behavior 6).

---

## Setup

Use the variables from the
[revocation runbook setup](verifier-key-revocation.md#setup). For the drill:

```bash
export VERIFIER=G...DRILL_COMPROMISED_VERIFIER     # synthetic; its key is the "compromised" one
export VERIFIER_KEY=<drill-compromised-identity>
export TRUSTED_VERIFIER_KEY=<trusted-verifier-identity>
export TRUSTED_VERIFIER_ADDR="$(stellar keys address "$TRUSTED_VERIFIER_KEY")"
```

All identities and holders are synthetic, testnet-only accounts. Do not use
real KYC subjects.

### Seed the scenario (before T0)

The drill lead prepares the following, without telling the investigator which
subjects are which:

| Subject | Seeded by | Purpose in the drill |
|---|---|---|
| `LEGIT_1`, `LEGIT_2` | `$VERIFIER` approves | Legitimate holders that must be restored |
| `FRAUD_1`, `FRAUD_2` | `$VERIFIER` approves, after a recorded "compromise time" | Fraudulent approvals that must stay revoked |
| `REAPPROVED_1` | `$VERIFIER` approves, then `$TRUSTED_VERIFIER_ADDR` re-approves | Exercises behavior 4: bulk revoke also revokes this holder |
| `VICTIM_1` | `$TRUSTED_VERIFIER_ADDR` approves, then `$VERIFIER` revokes it after the compromise time | An attacker-caused disruption the investigator must find. It is **not** in `$VERIFIER`'s subject index (see step 3). |
| `CONTROL_1` | `$TRUSTED_VERIFIER_ADDR` approves; `$VERIFIER` never touches it | Must be unaffected by the whole drill |

Give `FRAUD_1` and `CONTROL_1` a token balance on an asset token, so transfer
impact can be observed.

**Optional, larger scenario.** To practice the 50-entry limit (behavior 3),
seed more than 50 subjects for `$VERIFIER`. This needs many funded accounts;
skip it unless the team has never practiced `revoke_batch` past entry 50.

Record the baseline:

```bash
stellar contract invoke --id "$KYC_ID" --source "$ADMIN_KEY" --network "$NETWORK" -- verifier_list_pub
stellar contract invoke --id "$CE_ID" --source "$ADMIN_KEY" --network "$NETWORK" -- get_rules
# For every seeded subject:
stellar contract invoke --id "$KYC_ID" --source "$ADMIN_KEY" --network "$NETWORK" \
  -- get_record --addr G...SUBJECT
```

---

## Drill procedure

### 1. Detection (T0)

The drill lead injects one signal, for example: "a holder we never onboarded
reports a working account", or "the verifier's operator reports a lost
laptop". Record T0.

The investigator confirms the signal from on-chain data, without acting yet:

```bash
# Every verifier action, oldest first; page with --start until the result is []
stellar contract invoke --id "$KYC_ID" --source "$ADMIN_KEY" --network "$NETWORK" \
  -- get_verifier_log --start 0 --limit 50
```

Each entry has `verifier`, `subject`, `action`, and `timestamp`. Pick out
entries where `verifier` is `$VERIFIER` from the suspected compromise time
onward, and look for approvals of unknown subjects and revocations or
rejections of known holders.

The drill lead declares **"compromise confirmed"** when the investigator can
name at least one suspicious entry. Record the time: **time to detect**.

### 2. Containment

Follow [runbook B1](verifier-key-revocation.md#b1-remove-the-verifier):
the registry admin runs `remove_verifier`. Record the transaction hash (there
is no event) and the time: **time to contain**.

Verify:

- `verifier_list_pub` no longer contains `$VERIFIER`.
- A simulated `approve` signed by `$VERIFIER_KEY` fails with `NotVerifier` (`2`):

  ```bash
  stellar contract invoke --id "$KYC_ID" --source "$VERIFIER_KEY" --network "$NETWORK" --send=no \
    -- approve --verifier "$VERIFIER" --subject G...ANY_SYNTHETIC --tier 1 --expiry 0 --jurisdiction US
  ```

- `get_kyc_state` for `FRAUD_1` is **still** `Approved` (behavior 1). The
  scribe notes that containment alone has not removed the fraudulent
  approvals.

Decide whether to pause ([runbook B2](verifier-key-revocation.md#b2-decide-whether-to-pause-transfers)).
In the drill, practice the decision; pause only if the team also wants to
rehearse the [pause drill](emergency-pause-drill.md).

### 3. Holder impact assessment

Follow [runbook B3](verifier-key-revocation.md#b3-inventory-the-verifiers-subjects):
page through `get_subjects_by_verifier` and save `verifier-subjects.txt`.
For each subject, read `get_record` and classify it:

| Class | `get_record` shows | Expected subjects in the seeded scenario |
|---|---|---|
| Approved by the compromised key | `status` `Approved`, `verifier` = `$VERIFIER` | `LEGIT_1`, `LEGIT_2`, `FRAUD_1`, `FRAUD_2` |
| Re-approved by a trusted verifier | `status` `Approved`, `verifier` ≠ `$VERIFIER` | `REAPPROVED_1` |

**The index does not show holders the compromised key revoked or rejected.**
`revoke` and `reject` keep the record's existing `verifier` field, and the
subject index is keyed by that field (`write_record` in
`contracts/kyc-registry/src/lib.rs`). So `VICTIM_1` stays attributed to the
trusted verifier and is missing from `verifier-subjects.txt`. Find such
holders only in the `get_verifier_log` pages from step 1: entries with
`verifier` = `$VERIFIER` and `action` `revoke` or `reject`. For each, read
`get_lifecycle_history --subject <addr> --start 0 --limit 50` and add it to a
separate `victims.txt`. If the investigator relies on the index alone and
misses `VICTIM_1`, record it as a finding.

The compliance owner chooses Path 1 (bulk) or Path 2 (selective) from
[runbook B4](verifier-key-revocation.md#b4-revoke) and records why. With
Path 1, `REAPPROVED_1` will be revoked and must be restored in step 5.

The communications owner drafts the **containment** update from the
[incident update template](incident-update-template.md#2-containment). It
states which holders may be blocked, never which addresses were fraudulent.

### 4. Revocation

Run the chosen path from [runbook B4](verifier-key-revocation.md#b4-revoke).
Record every transaction hash and the `bulk_rvkd` `(verifier, revoked_count)`
event if Path 1 was used.

Observe holder impact on one revoked holder that has a balance:

```bash
stellar contract invoke --id "$CE_ID" --source "$ADMIN_KEY" --network "$NETWORK" \
  -- evaluate_transfer --from G...FRAUD_1 --to G...CONTROL_1 --amount 1
# Expected: Deny(FromKycRevoked)
```

The holder's token balance is unchanged; only transfers are blocked. See the
[Transfer-Denial Troubleshooting Matrix](transfer-denial-troubleshooting.md#sender-kyc).

### 5. Recovery

1. Investigator reviews the verifier log ([runbook B6](verifier-key-revocation.md#b6-review-what-the-key-did))
   and lists the holders to restore: `LEGIT_1`, `LEGIT_2`, `VICTIM_1`, and,
   on Path 1, `REAPPROVED_1`.
2. Compliance owner signs off the list.
3. Trusted verifier re-approves each holder with its real tier, expiry, and
   jurisdiction ([runbook B7](verifier-key-revocation.md#b7-restore-legitimate-holders)).
4. **Nobody runs `revoke_all_by_verifier` for `$VERIFIER` again** (behavior 4).
5. If a pause was used, unpause after the compliance owner agrees.

Record the time recovery completes: **time to recover**.

---

## Recovery verification

Every check must pass before the drill is closed. A failure is a finding; do
not fix it silently.

| # | Check | Command or method | Pass condition |
|---|---|---|---|
| 1 | Compromised key removed | `verifier_list_pub` | Does not contain `$VERIFIER` |
| 2 | Compromised key cannot write | Simulated `approve` signed by `$VERIFIER_KEY` | Fails with `NotVerifier` (`2`) |
| 3 | Fraudulent approvals revoked | `get_kyc_state` for `FRAUD_1`, `FRAUD_2` | `Revoked` |
| 4 | Fraudulent holders blocked | `evaluate_transfer` from `FRAUD_1` | `Deny(FromKycRevoked)` |
| 5 | Legitimate holders restored | `get_record` for `LEGIT_1`, `LEGIT_2`, `VICTIM_1` (and `REAPPROVED_1` on Path 1) | `status` `Approved`, `verifier` = `$TRUSTED_VERIFIER_ADDR` |
| 6 | Restored holders can transfer | `evaluate_transfer` between two restored holders | `Allow` |
| 7 | No index entry left approved under the compromised key | `get_record` for every line of `verifier-subjects.txt` | None shows `Approved` with `verifier` = `$VERIFIER` |
| 8 | Unaffected holder untouched | `get_record` for `CONTROL_1` | Same as the baseline |
| 9 | Engine state as before | `get_rules` | Same as the baseline, including `"paused": false` |
| 10 | Counts reconcile | Drill record | Every line of `verifier-subjects.txt` and `victims.txt` is in exactly one class from step 3; the restored count matches the signed-off list |

---

## Evidence to preserve

Preserve evidence **before** recovery changes records, and store it with the
deployment's incident records, outside this repository. The subject list links
addresses to KYC status: handle it under your data-handling policy (see
[metadata-retention-policy.md](metadata-retention-policy.md)) and keep it out
of public tickets and chat.

Keep:

- The completed [drill record](#drill-record-template).
- The `get_verifier_log` pages read in step 1, as raw output.
- `verifier-subjects.txt`, `victims.txt`, and the `get_record` output for each subject,
  captured **before** revocation and again after recovery.
- `get_lifecycle_history` for every subject the investigator flagged.
- Transaction hashes for `remove_verifier`, `revoke_all_by_verifier`, each
  `revoke_batch`, each re-approval, and any `pause` / `unpause`.
- The `bulk_rvkd` event and the `evaluate_transfer` outputs from steps 4 and
  verification check 6.
- Timestamps for T0, compromise confirmed, containment, revocation complete,
  recovery complete, and drill end.
- The draft holder notices.
- Findings and their owners.

Do **not** keep secret keys, seed phrases, wallet exports, real holder names,
or KYC documents.

---

## Drill record template

```markdown
### Compromised-verifier drill <DRILL-ID>

| Field | Value |
|---|---|
| Drill ID | |
| Level | Local rehearsal / Testnet / Standalone |
| KYC registry contract ID | |
| Compromised verifier (public address) | |
| Trusted verifier (public address) | |
| Drill lead / Registry admin / Investigator / Compliance owner | |
| Detection signal injected | |
| T0 (UTC) | |
| Compromise confirmed (UTC) — time to detect | |
| `remove_verifier` tx hash (UTC) — time to contain | |
| Pause used | Yes (tx hashes) / No (reason) |
| Subjects in index (N) | |
| Revocation path and reason | Path 1 bulk / Path 2 selective |
| `bulk_rvkd` count and `revoke_batch` tx hashes | |
| Subjects revoked | |
| Subjects restored (signed off by, UTC) | |
| Recovery complete (UTC) — time to recover | |
| Recovery checks 1–9 | Pass / Fail (list failures) |
| Findings and owners | |
| Next drill due | |
```

---

## Validation record

| Item | Value |
|---|---|
| Function and argument names | Checked against `contracts/kyc-registry/src/lib.rs`: `remove_verifier(caller, verifier)`, `approve(verifier, subject, tier, expiry, jurisdiction)`, `revoke_all_by_verifier(caller, verifier)`, `revoke_batch(verifier, subjects)`, `get_subjects_by_verifier(verifier, start, limit)`, `get_verifier_log(start, limit)`, `get_kyc_state(addr)`, `get_record(addr)`; and `evaluate_transfer` in `contracts/compliance-engine/src/lib.rs` |
| Registry behaviors | Referenced from [verifier-key-revocation.md](verifier-key-revocation.md#how-the-registry-behaves), which names the test for each |
| Level 1 commands | Listed for the rehearsal; **not run** when this guide was written. Record the result of the first run here. |
| Network behavior | **Not exercised.** No testnet or mainnet drill was performed for this guide; record the first live drill using the template above. |

**Assumptions.**

- The registry admin and at least one trusted verifier are separate,
  available identities on the drill network.
- Drill frequency is set by the deployment's compliance owner; this guide does
  not prescribe one.

**Review:** compliance and security wording needs maintainer review before this
guide is used to plan a production response.
