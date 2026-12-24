# Bug Reproduction Checklist

Use this checklist when filing a bug with the
[bug report template](../.github/ISSUE_TEMPLATE/bug_report.md), and when
triaging one under the [issue triage workflow](../.github/triage-workflow.md).
A report that covers every item below can be reproduced by a maintainer without
asking follow-up questions.

> **Scope:** this page lists what a report must contain and where to find each
> value. It does not change any contract, SDK, or frontend behavior. For SDK
> escalations that go to a support channel instead of a GitHub issue, use the
> [SDK support escalation template](sdk-support-escalation-template.md).

---

## 1. Versions

| Item | Where to find it | Required for |
|---|---|---|
| Veritoken commit or release | `git rev-parse --short HEAD` in your clone, or the release tag (for example `v0.1.0`) | All bugs |
| Contract crate version | `version` in `contracts/<contract>/Cargo.toml` | Contract bugs |
| SDK version | `version` in [`sdk/package.json`](../sdk/package.json) | SDK bugs |
| Resolved Stellar SDK version | `npm ls @stellar/stellar-sdk` in your project | SDK and frontend bugs |
| Frontend version | `version` in [`frontend/package.json`](../frontend/package.json) | Frontend bugs |
| Tooling | `node --version`, `rustc --version`, `stellar --version` | Build, test, and deployment bugs |

- [ ] I included the commit or release, not only "latest".
- [ ] I included the version of each package involved in the bug.

## 2. Network

- [ ] I named the network: `testnet`, `mainnet`, `futurenet`, or `standalone`.
  These are the identifiers from the
  [SDK network selection matrix](sdk-network-selection-matrix.md).
- [ ] For a custom endpoint, I included the Horizon and Soroban RPC URLs with
  any credentials or API keys removed.
- [ ] I said whether the bug also happens on another network, or that I did not
  check. Do not report a network as affected unless you tried it.

## 3. Contract IDs and transactions

- [ ] I included the public contract ID (`C...`) of each affected contract.
  For frontend bugs, these are the `VITE_*` contract ID values described in
  [frontend-environment.md](frontend-environment.md).
- [ ] If a transaction was submitted, I included its transaction hash.
- [ ] If the bug is a rejected transfer, I included the contract error code or
  deny reason (see the [contract error catalog](contract-error-catalog.md) and
  [transfer denial troubleshooting](transfer-denial-troubleshooting.md)).

## 4. Wallet and browser (frontend bugs)

- [ ] Wallet name and version (for example Freighter, Ledger, or
  WalletConnect).
- [ ] Whether the wallet's selected network matches the app's network (see
  [network mismatch warning](network-mismatch-warning.md)).
- [ ] Browser name and version, and operating system.
- [ ] Whether the bug happens in a private window with other extensions
  disabled.

## 5. Steps and results

- [ ] Numbered steps, starting from a known state (for example "fresh
  `bash scripts/setup-local.sh --deploy`" or "connected wallet on testnet").
- [ ] The exact command, SDK call, or UI action for each step.
- [ ] What happened (current behavior) and what you expected.
- [ ] How often it happens: every time, sometimes, or once.

## 6. Logs

- [ ] The exact error text, copied rather than paraphrased.
- [ ] Browser console output for frontend bugs.
- [ ] CLI or script output for deployment and contract bugs, including the
  failing command.
- [ ] Logs are trimmed to the relevant part and redacted (see below).

## 7. Redaction

Public chain identifiers help diagnosis and may be shared. Everything else
should be removed before you post.

| Safe to share | Never share |
|---|---|
| Public account addresses (`G...`) | Secret keys (`S...`), seed phrases, mnemonics |
| Contract IDs (`C...`) | Contents of `.env`, `.env.docker`, or CI secrets |
| Transaction hashes | API keys, RPC credentials, auth tokens |
| Network name and public endpoint URLs | Names, documents, or other KYC data about real people |
| Contract error codes | Full request or response bodies that contain the items above |

- [ ] I searched the report for `S...` secret keys, seed words, and tokens.
- [ ] I replaced personal or KYC details with synthetic values (for example
  `holder-A`, jurisdiction `US`).
- [ ] If the bug is a security vulnerability, I did **not** open a public
  issue and followed [SECURITY.md](../SECURITY.md) instead.

---

## For triagers

1. Check the report against sections 1–6. If an item needed for the affected
   area is missing, ask for it and wait before assigning the issue.
2. If the report contains a secret or personal data, edit or hide the content
   first. Ask the reporter to rotate any exposed key.
3. Apply labels following the [triage workflow](../.github/triage-workflow.md),
   including a `network: …` label when the network is known.
4. Try to reproduce on the same commit and network. Record in the issue the
   commit, network, and command you used, and whether it reproduced. Do not
   mark a network as reproduced unless you ran the steps there.
