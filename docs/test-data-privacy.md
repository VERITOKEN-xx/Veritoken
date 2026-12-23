# Test-Data Privacy Rules

These rules govern every piece of data that enters a Veritoken test suite:
fixtures, mock responses, generated contract IDs, screenshots, snapshots,
logs, and the validation evidence attached to issues and pull requests.

> **Scope:** This document is an operating procedure for contributors and
> reviewers. It does not change any product behavior. It consolidates rules
> that were previously spread across individual guides (see
> [Source-of-truth cross-references](#source-of-truth-cross-references)) so a
> contributor can satisfy them in one place.

Veritoken commits its test suites to a public repository and tokenizes
KYC-gated financial assets. Anything committed to a test file is therefore
published, and anything that resembles a real customer, holder, verifier, or
deployment can be mistaken for one during audit or support work. The rules
below keep test data synthetic and reviewable.

---

## 1. What counts as test data

| Surface | Location | Kind of data it holds |
| --- | --- | --- |
| Contract unit tests | `contracts/*/src/test.rs` | Soroban `Env` addresses, fictional entity names, metadata structs |
| Cross-contract integration suite | `tests/integration-suite/tests/` | Same as above, across contracts |
| Fuzz, smoke, dividend-regression suites | `tests/fuzz/`, `tests/smoke/`, `tests/dividend-regression/` | Generated addresses, deterministic amounts and sequences |
| Integration fixture plans and runner | `tests/integration/fixtures/` | Test accounts, constructor metadata, mock RPC responses, generated contract IDs |
| E2E suite | `tests/e2e/` (fixtures, specs, global setup) | Per-spec wallets, generated contract IDs, screenshots baselines, Playwright reports |
| SDK unit tests | `sdk/src/clients/*.test.ts`, `sdk/src/testing/` | Mock RPC responses, ledger sequences, mock hashes, synthetic addresses |
| Frontend unit tests and test doubles | `frontend/src/**/__tests__/`, `frontend/src/testing/` | Mock wallet identities, sample metadata, snapshot strings |
| Shell-script tests | `scripts/tests/` | Version strings and file paths only |
| Documentation examples | `docs/examples/`, walkthrough documents | Sample addresses, IDs, amounts shown to readers |
| Validation evidence | PR descriptions, issue comments, this document's records | Commands, output excerpts, addresses, hashes |

Anything in the right-hand column is governed by these rules, whether it is
committed or pasted into an issue.

---

## 2. Rules

### R1 — Synthetic identities and addresses only

Every Stellar identity used by a test must be generated, not borrowed from a
real person, customer, or funded account.

- Rust tests use Soroban `testutils`-generated addresses (for example
  `env.register_contract` / mock accounts). Never paste a `G…` public key or
  `S…`/`SC…` secret string into a Rust test.
- TypeScript fixtures derive keypairs deterministically from a label:
  - `tests/integration/fixtures/fixture-plans.ts` — sha256 of
    `veritoken-fixture:<label>` (accounts: `admin`, `investor`, `subject`,
    `unknown`)
  - `tests/e2e/fixtures/accounts.ts` — sha256 of `veritoken-e2e:<label>`
    (one labelled wallet per spec; labels are listed in `E2E_WALLET_LABELS`)

  Reuse these two helpers rather than inventing a third convention, so test
  identities stay reproducible and never collide with a wallet anyone owns.
- Public addresses written into documentation examples must be obvious
  placeholders (`G...SYNTHETIC_HOLDER_ADDRESS`, `C...`) rather than valid
  keys that could be confused with a real account.

### R2 — No secrets in fixtures, tests, snapshots, or evidence

- No private keys (`S…`/`SC…` strings), seed phrases, API tokens, webhook
  URLs with credentials, or `.stellar/` identity-file contents may appear in
  any tracked file.
- Test-suite commands in [CONTRIBUTING.md](../CONTRIBUTING.md) deliberately
  require no credentials; keep them that way. If a new test needs a signer,
  derive it per R1 instead of reading a secret from disk.
- Values that only exist to be secrets in examples must be visibly synthetic
  (for example `<REDACTED>`, `ADMIN_SECRET_KEY=...` placeholders) — see
  [docs/secret-safe-deployment.md](secret-safe-deployment.md) for the
  production-side rules.
- Generated artifacts that could capture environment values are already
  `.gitignore`d — `frontend/.env`, `frontend/.env.e2e.local`,
  `tests/e2e/fixtures/contract-ids.json`, `.env.docker`,
  `deploy-manifest.partial.json`, `deployment-verification-report.json`,
  `.stellar/`, `**/test_snapshots/`, and the Playwright report directories
  under `tests/e2e/`. Never commit them "temporarily", including in PRs.

### R3 — No personal, customer, or KYC data

- Never copy a real customer record, holder list, verifier roster, invoice,
  property file, or carbon-credit registry entry into a fixture or example.
- The repository's definition of what would count as personal data is the one
  in [docs/metadata-retention-policy.md](metadata-retention-policy.md)
  ("Data Not Collected"): individual names, government IDs, residential
  addresses, financial account numbers, and device identifiers. None of it
  may appear in test data either — on-chain fields and events are public,
  and so are our tests.
- Entity names and human-readable strings in fixtures must be fictional
  (`Acme Corp`, `Globex`, `INV-001`, `PROP-001`, `PROJ-001`, `Veritoken
  Property Holdings LLC`). Addresses inside property metadata must be
  clearly fictional places (`100 Synthetic Way, Example City, EX`), not real
  street addresses.
- KYC fixtures carry only the fields the contract stores — status, tier,
  expiry, jurisdiction code — attached to a synthetic address. There is no
  field in any fixture for a person's name or documents, and none may be
  added.

### R4 — No real network identifiers

- Contract IDs in fixtures and examples are synthetic (`C...` placeholders)
  or generated at runtime by the fixture runner / E2E global setup.
- A testnet contract ID may be referenced by a document only when the doc is
  explicitly about that deployment; record network and date in a comment and
  confirm the value is not sensitive. Mainnet contract IDs never belong in
  test data.
- Ledger sequences and account sequences in mocks stay small, deterministic,
  and documented (`sdk/src/testing/mockRpc.ts` defaults: ledger `1000`,
  sequence `"1"`).

### R5 — Documented exception: the standalone quickstart admin seed

Two files hardcode `SC5O7VZUXDJ6JBDSZ74DSERXL7W3Y5LTOAMRF7RQRL3TAGAPS7LUVG3L`:

- `tests/integration/fixtures/fixture-plans.ts` (`QUICKSTART_ADMIN_SECRET`)
- `tests/e2e/fixtures/accounts.ts` (`QUICKSTART_ADMIN_SECRET`)

This is the well-known root account seed published by the
`stellar/quickstart --standalone` image. It funds only the throwaway local
container started by the integration/E2E suites, is invalid on testnet and
mainnet, and cannot be "leaked" — it is public by design. The exception is
limited to this exact value in these two constants. Any additional signing
identity must follow R1, and the constant must keep a comment stating it is
the standalone-only quickstart root key.

### R6 — Evidence hygiene

- Validation records attached to issues, PRs, or documents (including
  Section 5 of
  [docs/sdk-fixture-refresh-checklist.md](sdk-fixture-refresh-checklist.md))
  may contain commands and their exit status, plus redacted or synthetic
  values only.
- Shorten addresses to first/last four characters (`GABC…WXYZ`) unless the
  full synthetic address is required to reproduce a step.
- Do not mark network-dependent behavior as verified unless it was actually
  exercised; record environment limits instead (this matches the convention
  used across the `docs/` operating guides).

### R7 — Pre-review checklist

Before requesting review on a change that touches any surface in Section 1:

- [ ] Every identity in new or changed test code is generated (R1) or is the
      documented standalone seed (R5).
- [ ] No secret-shaped string, real email, personal name, real street
      address, real customer/KYC record, or mainnet contract ID was added.
- [ ] Generated artifacts remain untracked; nothing under the R2 ignore list
      was committed.
- [ ] The self-check commands in Section 3 were run and produced only the
      expected findings.
- [ ] Validation evidence in the PR follows R6.

---

## 3. Self-check commands

Run these from the repository root (they use `git grep`, so they work with
plain Git on any OS and only scan tracked files):

```bash
# Secret-shaped Stellar seeds — must return only the two documented
# standalone constants from R5.
git grep -nE 'SC[A-Z0-9]{54}' -- ':!package-lock.json' ':!**/package-lock.json'

# Email-shaped strings — must return nothing (docs use placeholders, never
# real addresses).
git grep -nE '[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}' \
  -- ':!package-lock.json' ':!**/package-lock.json'

# Full-length public keys and contract IDs — review every hit and confirm
# each is a runtime-generated value, an obviously synthetic placeholder, or a
# documented testnet reference per R4.
git grep -nE '([GC])[A-Z2-7]{55}' -- tests docs sdk frontend scripts
```

The seed scan's allowed output is exactly:

```
tests/e2e/fixtures/accounts.ts:<line>: "SC5O7...LUVG3L";
tests/integration/fixtures/fixture-plans.ts:<line>: "SC5O7...LUVG3L";
```

Any further hit is a defect: remove the value (replace with an R1-derived
identity) rather than adding it to the allow-list. If a whole class of new
false positives appears (for example hash fixtures matching the address
pattern), narrow the pathspecs — do not weaken the patterns.

The address scan's expected findings are confined to public keys with no
corresponding secret material, in three groups:

- Canonical Stellar documentation vectors reused as unit-test constants
  (`ALICE`/`BOB`/`ADMIN` addresses in `sdk/src/**/*.test.ts`, the friendbot
  example account, and the checksum-example account).
- Checksum-shaped synthetic strings in frontend tests and `docs/examples`
  (all-zero `GAAAA…WHF`, alphabet filler, and the
  `…CCWNA`/`…CCWNB` checksum pair used to prove validation rejects a bad
  checksum).
- Runtime-generated values are not in this list at all — they only exist in
  ignored artifacts such as `tests/e2e/fixtures/contract-ids.json`.

A new literal `G…`/`C…` string is acceptable only with a comment naming its
origin (documentation vector or synthetic construction). A hit that is none
of the above — in particular anything traceable to a real deployment or a
real person's account — is a defect. Public keys are not secrets, so these
vectors are safe; the rule exists to keep *unattributable* literals out of
the repository.

The scans verify shape, not intent: they cannot tell a fictional street
address from a real one, so entity names, addresses, and human-readable
metadata still need the R3 review pass by a contributor familiar with the
affected suite.

---

## 4. Suite-by-suite reference

| Suite | Narrowest command (working dir) | Fixture source of identities |
| --- | --- | --- |
| One contract crate | `cargo test -p <crate> --features testutils` (repo root) | Soroban `testutils` accounts in `contracts/*/src/test.rs` |
| Integration suite | `cargo test -p integration-tests --features testutils` (repo root) | `testutils` accounts; fictional metadata strings |
| Smoke / fuzz / dividend suites | `cargo test -p smoke-tests` / `-p fuzz-tests --features testutils` / `-p dividend-regression-tests --features testutils` (repo root) | `testutils` accounts, deterministic amounts |
| Integration fixture plans | `npm run test:unit` (`tests/integration/`) | `veritoken-fixture:` derived keypairs + R5 standalone admin |
| Lifecycle on local node | `npm run test:lifecycle` (`tests/integration/`) | Same accounts, deployed against the throwaway standalone container |
| Browser E2E | `npm test` (`tests/e2e/`) | `veritoken-e2e:` labelled keypairs + R5 standalone admin; contract IDs generated by global setup |
| SDK tests | `npm test` (`sdk/`) | Mock RPC from `sdk/src/testing/mockRpc.ts`; synthetic addresses per R1/R4 |
| Frontend tests | `npm test` (`frontend/`) | In-test mocks and `frontend/src/testing/` doubles; no real wallet |
| Shell-script tests | `bash -n` per [CONTRIBUTING.md](../CONTRIBUTING.md) | Version strings and paths only |

Commands above mirror the full reference in
[CONTRIBUTING.md](../CONTRIBUTING.md#full-command-reference); if a command
changes there, update this table in the same pull request.

---

## 5. Source-of-truth cross-references

These documents state adjacent or overlapping rules; this page is the
canonical home for test-data privacy, and they point here rather than
re-stating the rules:

- [docs/metadata-retention-policy.md](metadata-retention-policy.md) — what
  production on-chain data may contain; R3 inherits its PII definition.
- [docs/secret-safe-deployment.md](secret-safe-deployment.md) — secret
  handling for deployment environments; R2 covers the test-side equivalent.
- [docs/sdk-fixture-refresh-checklist.md](sdk-fixture-refresh-checklist.md)
  — when to refresh SDK fixtures; its synthetic/redaction rules defer to
  this page.
- [docs/kyc-jurisdiction-tier-guidance.md](kyc-jurisdiction-tier-guidance.md)
  and [docs/invoice-metadata-quality-checklist.md](invoice-metadata-quality-checklist.md)
  — operator-facing "no PII in on-chain fields" rules that test metadata must
  also satisfy.
- [docs/operator-alert-prioritization.md](operator-alert-prioritization.md)
  — the existing instruction not to paste real identities or secrets into
  fixtures, screenshots, or issues.

---

## 6. Assumptions, decisions, and validation evidence

Recorded so a reviewer can reproduce this work without private context.

**Assumptions**

- "Test suites" means every surface in Section 1, because all of them commit
  data to the public repository and all of them were reachable by the scans
  below.
- The two hardcoded `SC…` constants are treated as safe solely because they
  are the quickstart standalone root seed (R5); this was verified against
  how the suites start the container (`docker compose up -d`, standalone
  network passphrase) and is not a license for further hardcoded seeds.

**Decisions and alternatives considered**

- A CI secret-scanning job was considered and rejected for this change: it
  adds workflow surface beyond the smallest fix, and the
  `git grep` self-check in Section 3 already gives contributors a
  reproducible, tool-free gate consistent with how this repository checks
  Markdown links and shell syntax.
- Rewriting existing Rust fixture names wholesale was rejected: they are
  already fictional (`Acme Corp`), and bulk edits would obscure review. One
  property-fixture street address that named a real location was replaced
  with a fictional one; no test asserts that string (verified by the address
  scan below returning only the fixture definition site).
- While aligning the test-suite guides, two stale `wasm32-unknown-unknown`
  build instructions were corrected to `wasm32v1-none` in
  [CONTRIBUTING.md](../CONTRIBUTING.md) and
  [tests/integration/README.md](../tests/integration/README.md), matching the
  fixture runner's `WASM_DIR` (`target/wasm32v1-none/release`) and the
  canonical mismatch note in
  [docs/troubleshooting.md](troubleshooting.md#wasm-target-name-mismatch-wasm32v1-none-vs-wasm32-unknown-unknown).
  Other documents still carrying the stale target (deployment, incident, and
  mainnet guides) are out of scope here; that pre-existing drift is recorded
  in the troubleshooting page above.

**Validation evidence**

- Repo-wide tracked-file scan (PowerShell equivalents of the Section 3
  patterns, excluding `package-lock.json`):
  - `SC[A-Z0-9]{54}` → exactly the two R5 constants in
    `tests/e2e/fixtures/accounts.ts` and
    `tests/integration/fixtures/fixture-plans.ts`.
  - Email-shaped strings → none.
  - PII keywords (passport, birthdate, national ID, social security) → only
    prohibitive wording inside `docs/` guides; none in fixtures.
  - `1 Market St` → only the property fixture definition (now fictional).
  - `([GC])[A-Z2-7]{55}` → hits only in `sdk/src/**/*.test.ts`,
    `frontend/src/**/__tests__/`, and `docs/examples/`, all matching the
    documented public-key vector groups in Section 3; no secret-shaped
    counterpart exists for any of them.
- Relative links in every Markdown file touched by this change
  (`docs/test-data-privacy.md`, `docs/sdk-fixture-refresh-checklist.md`,
  `docs/metadata-retention-policy.md`, `CONTRIBUTING.md`, `README.md`,
  `tests/integration/README.md`, `tests/e2e/README.md`) were resolved with
  the procedure in
  [CONTRIBUTING.md](../CONTRIBUTING.md#checking-documentation-links); every
  target exists. Anchors were checked against the headings they name.
- `npm run test:unit` in `tests/integration/` was **not** executed in this
  environment (no Node install available for that workspace here); the
  fixture edit keeps the constructor-argument shape asserted by
  `tests/integration/fixture-plans.unit.test.ts` unchanged (string field,
  same length limits) so no behavioral change is expected. Any contributor
  with the workspace installed should run it before merging, per the
  checklist row in [CONTRIBUTING.md](../CONTRIBUTING.md).
- Network-dependent suites (`test:lifecycle`, E2E) were not exercised; no
  claim in this document depends on them.

**Review**

- Domain-sensitive wording (KYC, compliance, PII) was aligned with
  [docs/metadata-retention-policy.md](metadata-retention-policy.md) and the
  KYC guides listed in Section 5. A maintainer familiar with the compliance
  contracts should still confirm this page before it is treated as policy,
  per the issue's review requirement.
