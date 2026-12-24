# Customer-Facing Incident Update Template

Use these templates to tell holders, issuers, and integrators what is happening
during an incident. There is one template for each phase: detection,
containment, recovery, resolution, and follow-up. Each has a deadline, so
nobody goes long without an update.

This page covers only **what to say**. For **what to do**, follow the
[Incident Response Runbook](incident-response.md). The runbook's
[Holder Communication](incident-response.md#5-holder-communication) section
points here.

---

## Before you send anything

- **One owner.** The communications owner sends every update. The incident
  owner approves the facts, and the compliance owner approves anything about
  KYC status, eligibility, or regulators.
- **Only verified facts.** Say "we are investigating" until you know. Never
  write "no funds were lost", "balances are safe", or "this will not happen
  again" unless the incident owner has checked it. A balance you have not
  checked is not "safe".
- **No sensitive data.** Do not include holder addresses, names, KYC details,
  amounts per holder, attacker addresses, or exploit details. Contact affected
  holders privately.
- **Name the network.** Always write `mainnet` or `testnet`.
- **UTC times and ledger numbers.** Use `YYYY-MM-DD HH:MM UTC`. Add the ledger
  number when an on-chain action (pause, unpause, revocation) happened.
- **Always promise the next update** with a time, even if nothing has changed.
- **Same channels every time.** Post every update in all of the deployment's
  official channels, in the same order, and keep a dated copy.

### Update timing

The deadlines match the runbook: first notice within 1 hour, updates every
2 hours while the incident is open, and a post-mortem within 5 business days.

| Phase | Send when | Deadline | Next update promised |
|---|---|---|---|
| 1. Detection | An incident is confirmed and holders could notice it | Within **1 hour** of confirmation | Within 2 hours |
| 2. Containment | A containment action is live (pause, verifier removed, revocations) | Within **1 hour** of the action | Within 2 hours |
| Ongoing | Nothing new to report | Every **2 hours** while open | Within 2 hours |
| 3. Recovery | Service is being restored (unpause, re-approvals) | When restoration starts | When restoration is complete |
| 4. Resolution | Service is fully restored and verified | Within **1 hour** of verification | Post-mortem date |
| 5. Follow-up | The post-incident review is done | Within **5 business days** of resolution | None |

If an internal deadline is missed, send the update anyway and do not apologise
for the delay at length.

---

## Placeholders

| Placeholder | What to put | Example (synthetic) |
|---|---|---|
| `<DATE> <TIME>` | UTC timestamp of the update | `2026-01-15 14:05 UTC` |
| `<NETWORK>` | `mainnet` or `testnet` | `mainnet` |
| `<INCIDENT_ID>` | Your internal incident reference | `INC-0007` |
| `<AFFECTED>` | What holders notice, in plain words | "token transfers", "invoice settlement and redemption", "transfers for some holders whose KYC approval is under review" |
| `<NOT_AFFECTED>` | What still works, only if verified | "balances are unchanged; dividend claims still work" |
| `<LEDGER>` | Ledger number of the on-chain action | `51234567` |
| `<SUPPORT>` | The deployment's support contact | `support@example.com` |
| `<NEXT_UPDATE>` | UTC time of the next update | `16:00 UTC` |

---

## 1. Detection

```
[VERITOKEN NOTICE — <DATE> <TIME> UTC — <INCIDENT_ID>]

We are investigating an issue affecting <AFFECTED> on <NETWORK>.

What we know: <one sentence, verified facts only>
What you may notice: <for example, "transfers may fail" or "no change for now">
What you should do: <for example, "no action is needed" or "please do not retry failed transfers yet">

We will post the next update by <NEXT_UPDATE>.

— Veritoken Operations
```

Do not speculate about cause or impact in this message.

---

## 2. Containment

Use the variant that matches the action taken. Add the ledger number.

**Transfers paused** ([runbook §1](incident-response.md#1-emergency-pause)):

```
[VERITOKEN UPDATE — <DATE> <TIME> UTC — <INCIDENT_ID>]

As a precaution, token transfers on <NETWORK> were paused at <TIME> UTC
(ledger <LEDGER>). While paused, transfers will fail. <NOT_AFFECTED>

We are still investigating. We will post the next update by <NEXT_UPDATE>.

— Veritoken Operations
```

A compliance pause does not stop every contract function. Before writing
`<NOT_AFFECTED>`, check
[what a pause does and does not stop](emergency-pause-drill.md#what-a-pause-does-and-does-not-stop).

**Invoice settlement paused** (`pause_lifecycle`):

```
[VERITOKEN UPDATE — <DATE> <TIME> UTC — <INCIDENT_ID>]

Invoice settlement and redemption on <NETWORK> were paused at <TIME> UTC
(ledger <LEDGER>). Invoice token transfers are not affected by this pause.

We will post the next update by <NEXT_UPDATE>.

— Veritoken Operations
```

**KYC verifier withdrawn** ([runbook §3](incident-response.md#3-compromised-verifier-response)):

```
[VERITOKEN UPDATE — <DATE> <TIME> UTC — <INCIDENT_ID>]

We have withdrawn one KYC verifier from service on <NETWORK> while we review
approvals it issued. Some holders' KYC approvals have been suspended as a
precaution. If your approval was suspended, your token balance is unchanged,
but transfers from or to your address will fail until it is re-verified.

We are contacting affected holders directly. Please do not share personal or
KYC documents in public channels.

We will post the next update by <NEXT_UPDATE>.

— Veritoken Operations
```

Say "suspended" in public, not "fraudulent". Whether an individual holder is
re-approved is a compliance decision; do not promise it.

**Admin key rotation** ([runbook §2](incident-response.md#2-admin-key-rotation)):
usually no holder-facing message is needed, because balances and KYC records do
not change. Tell operators and integrators which key is now the admin.

---

## Ongoing (no change)

```
[VERITOKEN UPDATE — <DATE> <TIME> UTC — <INCIDENT_ID>]

Our investigation of the issue affecting <AFFECTED> on <NETWORK> continues.
There is no change to the current status: <one line, for example "transfers remain paused">.

We will post the next update by <NEXT_UPDATE>.

— Veritoken Operations
```

---

## 3. Recovery

```
[VERITOKEN UPDATE — <DATE> <TIME> UTC — <INCIDENT_ID>]

We have started restoring <AFFECTED> on <NETWORK>.

<For a pause:> Transfers were resumed at <TIME> UTC (ledger <LEDGER>).
<For a verifier incident:> Holders whose approvals were suspended are being
re-verified. We are contacting each affected holder directly.

We will confirm when restoration is complete, by <NEXT_UPDATE>.

— Veritoken Operations
```

---

## 4. Resolution

Send this only after the runbook's verification steps have passed (for
example the [pause drill post-checks](emergency-pause-drill.md#post-drill-verification)
or [runbook B5](verifier-key-revocation.md#b5-verify)).

```
[VERITOKEN UPDATE — <DATE> <TIME> UTC — <INCIDENT_ID>]

The issue affecting <AFFECTED> on <NETWORK> has been resolved as of <TIME> UTC
(ledger <LEDGER>).

What happened: <one or two sentences, verified, without exploit details>
Impact: <verified scope, for example "transfers were unavailable for 47 minutes"
or "a small number of holders had KYC approvals suspended">
What we did: <short list of actions, in plain words>

If a transaction failed during the incident, you can retry it now. If you
still have a problem, contact <SUPPORT> and quote <INCIDENT_ID>.

We will publish a full review by <DATE>.

— Veritoken Operations
```

---

## 5. Follow-up

Publish within 5 business days of resolution. It covers the same points as the
runbook's [post-incident review](incident-response.md#post-incident).

```
[VERITOKEN POST-INCIDENT REVIEW — <INCIDENT_ID>]

Summary: <what happened, in plain words>

Timeline (UTC):
- <DATE> <TIME> — detected
- <DATE> <TIME> — contained (<action>, ledger <LEDGER>)
- <DATE> <TIME> — recovery started
- <DATE> <TIME> — resolved

Root cause: <verified cause; omit details that would help repeat an attack>
Impact: <verified scope>
What we changed: <fixes already deployed>
What we will change: <planned fixes, with target dates>

Questions: <SUPPORT>

— Veritoken Operations
```

---

## Validation record

| Item | Value |
|---|---|
| Timings | Match [incident-response.md §5](incident-response.md#5-holder-communication): first notice within 1 hour, update within 2 hours, post-mortem within 5 business days |
| On-chain statements | "Balance unchanged" for a revoked holder and "transfers fail" follow [verifier-key-revocation.md](verifier-key-revocation.md#how-the-registry-behaves); pause scope follows [emergency-pause-drill.md](emergency-pause-drill.md#what-a-pause-does-and-does-not-stop) |
| Examples | All placeholders and examples are synthetic; `example.com` is a reserved domain |
| Network behavior | Not applicable: this page contains no commands |

**Assumptions.** Official channels, the support contact, and who may approve
an update are set by each deployment; this template does not prescribe them.

**Review:** wording about funds, KYC status, and regulators needs
compliance-owner review before it is used in a live incident.
