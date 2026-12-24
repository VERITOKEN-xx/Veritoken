# Security Review Evidence Template

Use this template to record the evidence from one security review of Veritoken
contracts, SDK, frontend, or deployment scripts: what was in scope, which
threats were considered, what was found, who owns each fix, how it was
mitigated and retested, and what risk remains.

The [Security Review Checklist](security-checklist.md) says **what** to check.
This template records **what was checked and what happened**, so a later
reviewer, auditor, or release approver can follow the review without asking
the original reviewer.

Related documents:

- [Security Review Checklist and Hardening Playbook](security-checklist.md):
  the items to work through and the remediation steps for known findings.
- [Security Policy](../SECURITY.md): how to report a vulnerability privately.
- [Incident Response Runbook](incident-response.md): what to do if a review
  finds an issue that is already exploitable on a live deployment.
- [Pre-deployment go/no-go worksheet](pre-deployment-go-no-go-worksheet.md):
  where the review outcome feeds into a release decision.

---

## Rules for using this template

- **One record per review.** A review covers a fixed commit SHA and a fixed
  scope. If the scope changes, start a new record.
- **Synthetic or redacted values only.** Do not record secret keys, seed
  phrases, `.env` contents, API tokens, or personal or KYC data. Use public
  Stellar addresses, contract IDs, and transaction hashes, or placeholders such
  as `G...SYNTHETIC`.
- **Do not publish open, exploitable findings.** A record that contains a
  Critical or High finding that is not yet fixed must stay in a private,
  access-controlled location until the fix is deployed. Report such findings
  through the [Security Policy](../SECURITY.md), not a public issue or pull
  request.
- **Evidence over assertion.** Every **Pass** and every **Retest passed** needs
  the command, test name, or file and line that shows it. "Looked fine" is not
  evidence.
- **Do not mark network-dependent behavior as verified unless it was
  exercised.** If a check was only read in source, say so.
- **UTC timestamps** in ISO 8601 (`2026-12-21T10:00:00Z`).

---

## 1. Review summary

| Field | Value |
| --- | --- |
| Review ID | `SR-YYYY-NN` |
| Review type | Internal / External audit / Pre-release / Post-incident |
| Commit SHA reviewed | `<full 40-character SHA>` |
| Release or tag | `<vX.Y.Z or n/a>` |
| Review window | `<start>` – `<end>` (UTC) |
| Reviewer(s) | `<GitHub handle or role>` |
| Review owner (accountable for closing) | `<GitHub handle or role>` |
| Checklist version used | `docs/security-checklist.md` at `<commit SHA>` |
| Overall outcome | Not started / In progress / Findings open / Closed with residual risk / Closed |

## 2. Scope

Mark each component **In**, **Out**, or **Partial**. Give a reason for every
**Out** or **Partial**.

| Component | Path | In scope? | Notes |
| --- | --- | --- | --- |
| KYC registry | `contracts/kyc-registry` | | |
| Compliance engine | `contracts/compliance-engine` | | |
| Base RWA token | `contracts/rwa-token` | | |
| Invoice token | `contracts/invoice-token` | | |
| Property token | `contracts/property-token` | | |
| Carbon credit token | `contracts/carbon-credit-token` | | |
| Shared helpers | `contracts/token-helpers` | | |
| TypeScript SDK | `sdk/src` | | |
| Frontend | `frontend/src` | | |
| Deployment scripts | `scripts/deploy.sh`, `scripts/deployment/`, `deployment/` | | |
| Admin scripts | `scripts/admin/`, `scripts/veritoken-cli.sh` | | |
| Network configuration | `env/`, `frontend/.env.example`, `.env.docker.example` | | |

Out-of-scope items that a reader might assume were covered (for example
third-party dependencies, the Stellar network itself, Freighter, or off-chain
KYC providers):

- `<item>` — `<reason>`

## 3. Threat model

List the assets, actors, and trust boundaries the review assumed. Keep each
entry to one line; link to existing docs instead of repeating them.

### Assets

| Asset | Why it matters |
| --- | --- |
| Admin keys for each contract | Control configuration, minting, forced transfers, and pause |
| Verifier keys (KYC registry) | Approve, reject, and revoke holders |
| Holder balances | Direct financial value |
| KYC records and compliance rules | Decide who may transfer |
| Retirement receipts (carbon) | Permanent public record of retired credits |
| Dividend balances (property) | Funds owed to holders |

### Actors

| Actor | Trust level | Example capability |
| --- | --- | --- |
| Contract admin | Trusted, but key may be compromised | `propose_admin`, `propose_rules`, `pause` |
| KYC verifier | Trusted for KYC only | `approve`, `reject`, `revoke` |
| `compliance` role holder (`rwa-token`) | Trusted for freeze only | `freeze`, `unfreeze` |
| Token holder | Untrusted | `transfer`, `claim_dividend`, `retire` |
| Anyone | Untrusted | Read calls, permissionless calls such as `activate_rules` after the time-lock |

See [role-separation.md](role-separation.md) for the full role model.

### Trust boundaries and threats considered

| ID | Boundary | Threat | Checklist section |
| --- | --- | --- | --- |
| T1 | Asset token → KYC registry / compliance engine | Transfer bypasses KYC or compliance checks | [3. Transfer Flow](security-checklist.md#3-transfer-flow) |
| T2 | Caller → admin functions | Missing `require_auth` or privilege escalation | [1. Authorization](security-checklist.md#1-authorization) |
| T3 | Contract → persistent storage | Archived key read, TTL expiry | [2. Storage Safety](security-checklist.md#2-storage-safety) |
| T4 | Caller → numeric and string inputs | Overflow, zero amounts, bad expiry or jurisdiction | [4. Input Validation](security-checklist.md#4-input-validation) |
| T5 | Operator → deployment | Wrong WASM, wrong network, hot admin key | [5. Upgrade and Deployment](security-checklist.md#5-upgrade-and-deployment) |
| T6 | Browser → wallet / RPC | Secret in bundle, unsafe signing, wrong network | [6. Frontend Security](security-checklist.md#6-frontend-security) |
| `<T7>` | `<boundary>` | `<threat>` | `<section or n/a>` |

Threats considered and explicitly **not** assessed:

- `<threat>` — `<reason>`

## 4. Checklist results

Record one row per checklist item, using the outcomes defined in
[How to use this checklist](security-checklist.md#how-to-use-this-checklist).

| Checklist item | Contract / component | Outcome (Pass / Finding / N/A) | Evidence | Finding ID |
| --- | --- | --- | --- | --- |
| Admin-only functions call `require_auth` | `kyc-registry` | Pass | `contracts/kyc-registry/src/lib.rs:<line>`; `cargo test -p kyc-registry --features testutils <test name>` | — |
| `<item>` | `<component>` | | | |

## 5. Findings

Use one row per finding. Severity follows the checklist:
Critical / High / Medium / Low.

| Finding ID | Title | Severity | Component and function | Threat ID | Owner | Status |
| --- | --- | --- | --- | --- | --- | --- |
| `F-01` | `<short title>` | | `<contract>::<function>` | `T<n>` | `<handle or role>` | Open / Mitigated / Retest passed / Accepted / Won't fix |

Status meanings:

- **Open** — no fix merged yet.
- **Mitigated** — fix merged, not yet retested.
- **Retest passed** — fix retested; evidence recorded in [section 7](#7-retest).
- **Accepted** — risk accepted by the owner; recorded in [section 8](#8-residual-risk).
- **Won't fix** — not a real issue; reason recorded in the finding detail.

### Finding detail

Copy this block for each finding.

```text
Finding ID:      F-01
Title:           <short title>
Severity:        <Critical | High | Medium | Low>
Component:       <contract or path>
Function:        <function name or n/a>
Threat ID:       <T1..Tn>
Found by:        <handle or role>
Found at:        <UTC timestamp>
Description:     <what is wrong, in one or two sentences>
Impact:          <what an attacker or mistake could cause>
Reproduction:    <test name, command, or steps; synthetic values only>
Evidence:        <file:line, test output excerpt, or transaction hash>
Playbook entry:  <link to docs/security-checklist.md#... or n/a>
Owner:           <handle or role responsible for the fix>
Due:             <date>
```

## 6. Mitigations

| Finding ID | Mitigation | Pull request / commit | Merged at | Deployed to (network, contract ID) |
| --- | --- | --- | --- | --- |
| `F-01` | `<what changed>` | `<PR link or SHA>` | `<UTC>` | `<testnet / mainnet / not deployed>` |

If a mitigation is an operating control rather than a code change (for
example "admin key moved to multisig"), say so and name who confirmed it.

## 7. Retest

A finding is closed only after a retest by someone other than the author of
the fix, where possible.

| Finding ID | Retested by | Retested at | Method | Result | Evidence |
| --- | --- | --- | --- | --- | --- |
| `F-01` | `<handle>` | `<UTC>` | Unit test / Source review / Testnet transaction | Passed / Failed | `<command and outcome, or transaction hash>` |

Record the exact command used, for example:

```bash
cargo test -p compliance-engine --features testutils <test_name>
```

If the retest was a source review only, write **Source review only — not
executed** in the Result column.

## 8. Residual risk

List every risk that remains after mitigations, including accepted findings,
out-of-scope areas, and limits of the review.

| Risk | Source (finding ID, scope gap, or limit) | Likelihood | Impact | Accepted by | Accepted at | Revisit by |
| --- | --- | --- | --- | --- | --- | --- |
| `<risk>` | `<F-xx / scope / limit>` | Low / Medium / High | Low / Medium / High | `<handle or role>` | `<UTC>` | `<date or next release>` |

## 9. Environment and limits

| Field | Value |
| --- | --- |
| Rust toolchain | `<rustc --version output>` |
| Stellar CLI | `<stellar --version output>` |
| Node.js | `<node --version output>` |
| Network(s) exercised | None / standalone / testnet / mainnet (read-only) |
| What was **not** executed | `<for example: no mainnet calls, no fuzzing>` |

## 10. Sign-off

| Role | Name or handle | Decision | Date |
| --- | --- | --- | --- |
| Review owner | | Closed / Closed with residual risk / Not closed | |
| Contract maintainer | | Agree / Disagree | |
| Release approver (if pre-release) | | Go / No-go | |
