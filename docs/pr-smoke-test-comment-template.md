# Pull Request Smoke-Test Comment Template

Use this template to post a short comment on a pull request that says which
checks you ran, where you ran them, and anything that did not pass or was
skipped. It gives reviewers the evidence behind the
[pull request template](../.github/PULL_REQUEST_TEMPLATE.md) checklist without
them having to rerun everything.

Post it as a PR comment (or paste it into the PR description) after your last
push. If you push again, post a new comment or update the old one.

> **Keep it redacted.** Do not paste secret keys, seed phrases, `.env` files,
> full RPC URLs that contain API keys, or personal or KYC data. Public contract
> IDs, account addresses, and transaction hashes are fine when they help a
> reviewer.

---

## Template

Copy the block below and fill it in. Delete rows that do not apply to your
change.

```markdown
### Smoke test

**Commit tested:** `<short SHA>`
**Change type:** contracts / frontend / SDK / deployment scripts / docs only

#### Commands run

| Command | Working dir | Result |
| --- | --- | --- |
| `cargo fmt --check` | repo root | ✅ pass / ❌ fail / ⏭️ skipped |
| `cargo clippy --target wasm32v1-none` | repo root | |
| `cargo test -p <crate> --features testutils` | repo root | |
| `cargo test --features testutils` | repo root | |
| `npm run build` / `npm run lint` | `frontend/` | |
| `npm test` | `frontend/` / `sdk/` | |
| `npm run test:unit` | `tests/integration/` | |
| `bash -n <script>` | repo root | |

#### Environment

| Field | Value |
| --- | --- |
| OS | e.g. macOS 15 / Ubuntu 24.04 |
| Rust toolchain | output of `rustc --version` |
| Node.js | output of `node --version` |
| Stellar CLI | output of `stellar --version`, or "not used" |
| Network | none (offline) / local quickstart / testnet |

#### Exceptions

- <Anything that failed, was skipped, or was only partly run, and why.>
- <Known flaky or pre-existing failures, with a link to the issue if there is one.>
- <Networked checks that were **not** run, e.g. "did not deploy to testnet".>

#### Manual checks (optional)

- <UI flows clicked through, documents link-checked, etc.>
```

---

## Filled-in example

Synthetic values, for a change to one contract crate:

```markdown
### Smoke test

**Commit tested:** `abc1234`
**Change type:** contracts

#### Commands run

| Command | Working dir | Result |
| --- | --- | --- |
| `cargo fmt --check` | repo root | ✅ pass |
| `cargo clippy --target wasm32v1-none` | repo root | ✅ pass |
| `cargo test -p kyc-registry --features testutils` | repo root | ✅ pass |
| `cargo test --features testutils` | repo root | ✅ pass |
| `bash scripts/check-wasm-size.sh` | repo root | ✅ pass |

#### Environment

| Field | Value |
| --- | --- |
| OS | Ubuntu 24.04 |
| Rust toolchain | rustc 1.xx.x |
| Node.js | not used |
| Stellar CLI | not used |
| Network | none (offline) |

#### Exceptions

- Did not run `npm run test:lifecycle` in `tests/integration/` (needs Docker and a local node).
- No testnet deployment was done; behavior on a live network is unverified.
```

---

## Guidance

- **Pick commands from the repository, not memory.** The commands above come
  from [Test commands by area](../CONTRIBUTING.md#test-commands-by-area) in
  CONTRIBUTING.md. Run the narrowest command for your change first, then the
  full suite.
- **Say what was not run.** A skipped check listed under *Exceptions* is more
  useful to a reviewer than a missing row. Offline checks do not prove
  deployment readiness; see
  [Local-only vs. networked workflows](../CONTRIBUTING.md#local-only-vs-networked-workflows).
- **Use the result markers consistently:** ✅ pass, ❌ fail, ⏭️ skipped.
  Never mark a networked check as passed unless you actually ran it against
  that network.
- **Doc-only changes** can list only the link check from
  [Checking Documentation Links](../CONTRIBUTING.md#checking-documentation-links)
  and state "docs only — no build or tests run".
- **CI results are separate.** This comment records what you ran locally. The
  GitHub Actions checks on the PR are the authoritative CI result; link to a
  failing run under *Exceptions* if you know why it fails.
