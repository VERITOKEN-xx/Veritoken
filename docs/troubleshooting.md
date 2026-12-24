# Troubleshooting Guide

This guide covers the most common problems contributors and operators run into
when working with Veritoken — from initial setup through contract deployment and
frontend development. Each entry lists the symptom, the likely cause, and the
concrete fix.

---

## Table of Contents

- [Decision tree](#decision-tree) — start here if you are not sure which section applies

1. [Environment Setup](#1-environment-setup)
2. [Rust and Cargo](#2-rust-and-cargo)
3. [Contract Build and WASM](#3-contract-build-and-wasm)
4. [Stellar CLI and Deployment](#4-stellar-cli-and-deployment)
5. [Testnet Identity and Funding](#5-testnet-identity-and-funding)
6. [Contract Invocation Errors](#6-contract-invocation-errors)
7. [Reading Contract Error Messages](#7-reading-contract-error-messages)
8. [Frontend and Wallet](#8-frontend-and-wallet)
9. [CI Failures](#9-ci-failures)
10. [Client Factory Troubleshooting](#10-client-factory-troubleshooting)
11. [Contract-ID Rotation](#11-contract-id-rotation)
12. [Local setup troubleshooting decision tree](#12-local-setup-troubleshooting-decision-tree)

---

## Decision tree

Use this tree to find the right entry before reading a whole section. Answer
the first question that matches what you see, then follow the table for that
group. Each row links to an existing entry; this tree does not add new fixes.

### Step 1 — Where did the failure appear?

```text
Where did it fail?
├── Before any Veritoken command ran (tool missing, wrong version) ──► A. Toolchain
├── cargo build / cargo test / clippy / fmt ─────────────────────────► B. Build
├── docker compose / docker-health.sh / a container ─────────────────► C. Docker
├── scripts/deploy.sh, stellar keys, Friendbot ──────────────────────► D. Deployment
├── RPC timeout, CORS, wrong passphrase, wrong contract IDs ─────────► E. Network
├── Freighter, signing, "wallet not connected" ──────────────────────► F. Wallet
├── A deployed contract call returned an error ──────────────────────► G. Runtime
└── Only in CI, passes locally ──────────────────────────────────────► Section 9
```

If two groups seem to match, pick the earliest one in the list. A toolchain
problem often shows up later as a build error, and a network problem often
shows up later as a deployment error.

### A. Toolchain

| Symptom | Go to |
| --- | --- |
| `can't find crate for core` or target not installed | [Missing `wasm32v1-none` target](#missing-wasm32v1-none-target) |
| Docs or scripts mention `wasm32-unknown-unknown` | [WASM target name mismatch](#wasm-target-name-mismatch-wasm32v1-none-vs-wasm32-unknown-unknown) |
| Compiler version errors | [Wrong Rust toolchain version](#wrong-rust-toolchain-version) |
| `stellar: command not found` | [Stellar CLI not found](#stellar-cli-not-found) |
| `node --version` below 20, or syntax errors from npm packages | [Node.js version is too old](#nodejs-version-is-too-old) |
| `setup-local.sh` stops with "Python 3 not found" | Install Python 3; see [README — Quick Start](../README.md#quick-start) prerequisites |

### B. Build

| Symptom | Go to |
| --- | --- |
| `cargo check` passes but `cargo test` panics | [`cargo check` succeeds but `cargo test` panics](#cargo-check-succeeds-but-cargo-test-panics) |
| Clippy warnings fail the build | [Clippy warnings treated as errors](#clippy-warnings-treated-as-errors) |
| `cargo fmt` reports a diff | [`cargo fmt` diff in CI](#cargo-fmt-diff-in-ci) |
| WASM is larger than the budget | [WASM binary exceeds the size limit](#wasm-binary-exceeds-the-size-limit) and [contract-size-budget.md](contract-size-budget.md) |
| `std` symbol errors when targeting WASM | [`wasm32` build fails with `std` symbol errors](#wasm32-build-fails-with-std-symbol-errors) |
| Build succeeds but no `.wasm` file | [Build succeeds but WASM output is missing](#build-succeeds-but-wasm-output-is-missing) |
| `Cannot find module '@stellar/stellar-sdk'` | [`Cannot find module '@stellar/stellar-sdk'`](#cannot-find-module-stellarstellar-sdk) |
| SDK and frontend disagree on a dependency version | [Peer dependency mismatches](#peer-dependency-mismatches) |

### C. Docker

| Symptom | Go to |
| --- | --- |
| `stellar` container exits immediately, or port `8000` in use | [docker-environment.md — Troubleshooting](docker-environment.md#troubleshooting) |
| `contracts` container fails `cargo check` | [docker-environment.md — Troubleshooting](docker-environment.md#troubleshooting), then group B |
| `scripts/docker-health.sh` reports a service unhealthy | [docker-environment.md — Health Check](docker-environment.md#health-check) |
| Frontend in Docker shows blank contract IDs | [docker-environment.md — Building and Deploying Contracts](docker-environment.md#building-and-deploying-contracts) |
| Permission errors on mounted volumes (Linux) | [docker-environment.md — Troubleshooting](docker-environment.md#troubleshooting) |

### D. Deployment

| Symptom | Go to |
| --- | --- |
| `deploy.sh` reports `identity not found` | [`deploy.sh` fails with `identity not found`](#deploysh-fails-with-identity-not-found) |
| `stellar keys address` prints nothing | [`stellar keys address` returns nothing](#stellar-keys-address-returns-nothing) |
| Friendbot returns status `400` | [Friendbot returns `{"status": 400}`](#friendbot-returns-status-400) |
| `InsufficientFunds` during deploy | [`stellar contract deploy` returns `InsufficientFunds`](#stellar-contract-deploy-returns-insufficientfunds) |
| Deploy times out or returns `TxTooLate` | [`contract deploy` times out or returns `TxTooLate`](#contract-deploy-times-out-or-returns-txtoolate) |
| `deploy.sh` stopped part-way | [`deploy.sh` stops after an upload, deployment, or initializer](#deploysh-stops-after-an-upload-deployment-or-initializer) and [deployment-automation.md](deployment-automation.md) |
| Constructor rejects `--admin` | [Section 4 — Stellar CLI and Deployment](#4-stellar-cli-and-deployment) |

### E. Network

| Symptom | Go to |
| --- | --- |
| Browser shows CORS errors against the RPC | [CORS errors when querying the Stellar RPC](#cors-errors-when-querying-the-stellar-rpc) |
| Calls reach the wrong network, or the passphrase does not match | [Wrong network](#wrong-network) and [network-mismatch-warning.md](network-mismatch-warning.md) |
| Client factory reports missing contract IDs | [Missing contract IDs](#missing-contract-ids) |
| Clients still use old contract IDs after a redeploy | [Stale clients](#stale-clients) and [Section 11 — Contract-ID Rotation](#11-contract-id-rotation) |
| `VITE_*` values are `undefined` in the browser | [`VITE_*` env var is `undefined` in the browser](#vite_-env-var-is-undefined-in-the-browser) and [`.env` variables are missing or undefined at runtime](#env-variables-are-missing-or-undefined-at-runtime) |

### F. Wallet

| Symptom | Go to |
| --- | --- |
| Freighter is not detected | [Freighter wallet not detected](#freighter-wallet-not-detected) |
| Wallet connects but transactions do not sign | [Wallet connected but transactions do not sign](#wallet-connected-but-transactions-do-not-sign) |
| Unclear wallet status text in the UI | [wallet-disconnected-messaging.md](wallet-disconnected-messaging.md) |
| Wallet is on a different network from the app | [network-mismatch-warning.md](network-mismatch-warning.md) |

### G. Runtime (deployed contracts)

| Symptom | Go to |
| --- | --- |
| `Error(Contract, #N)` and you do not know what `N` means | [Section 7 — Reading Contract Error Messages](#7-reading-contract-error-messages) and [contract-error-catalog.md](contract-error-catalog.md) |
| `KycNotApproved` on `transfer` | [`KycNotApproved` (error code 2) on `transfer`](#kycnotapproved-error-code-2-on-transfer) |
| `TransferBlocked` on `transfer` | [`TransferBlocked` (error code 3) on `transfer`](#transferblocked-error-code-3-on-transfer) and [transfer-denial-troubleshooting.md](transfer-denial-troubleshooting.md) |
| `NotVerifier` when calling `approve` | [`NotVerifier` (error code 2 on KYC registry) when calling `approve`](#notverifier-error-code-2-on-kyc-registry-when-calling-approve) |
| `NoRecord` when reading KYC status | [`NoRecord` when reading KYC status](#norecord-when-reading-kyc-status) |
| Every transfer is denied at once | Check whether the compliance engine is paused; see [emergency-pause-drill.md](emergency-pause-drill.md) |
| Suspected key compromise or active exploit | Stop troubleshooting and follow [incident-response.md](incident-response.md) and the [Security Policy](../SECURITY.md) |

### Assumptions and limits

- The tree routes to entries that already exist in this guide or in the linked
  documents. It was checked by reading the headings and anchors of each target;
  no command was run.
- Anchors follow GitHub's heading-slug rules. If you rename a heading in this
  file, update the matching row above.
- Network-dependent fixes (Friendbot, RPC, Freighter) are not verified by this
  tree; follow each linked entry for its own validation steps.

---

## 1. Environment Setup

### Missing `wasm32v1-none` target

**Symptom**
```
error[E0463]: can't find crate for `core`
   = note: the `wasm32v1-none` target may not be installed
```

**Fix**
```bash
rustup target add wasm32v1-none
```

Verify the target is present:
```bash
rustup target list --installed | grep wasm32v1-none
```

---

### WASM target name mismatch (`wasm32v1-none` vs `wasm32-unknown-unknown`)

**Symptom**
Contracts build, but `scripts/check-wasm-size.sh`, `scripts/verify-artifacts.sh`
or `scripts/deploy.sh` report that `target/wasm32v1-none/release` is missing,
or CI fails while your local build succeeded.

**Cause**
The project targets `wasm32v1-none`. Older documentation and Soroban tutorials
use `wasm32-unknown-unknown`, which writes artifacts to
`target/wasm32-unknown-unknown/release/` — a directory none of the repository
scripts read.

**Which target is used where**

| Context | Target | Source of truth |
|---|---|---|
| Local builds | `wasm32v1-none` | `rust-toolchain.toml` (`targets = ["wasm32v1-none"]`) |
| CI (`ci.yml`, `build.yml`, `release.yml`, deploy/e2e/integration workflows) | `wasm32v1-none` | `dtolnay/rust-toolchain` step with `targets: wasm32v1-none` |
| Scripts (`check-wasm-size.sh`, `verify-artifacts.sh`, `deploy.sh`) | `wasm32v1-none` | default `WASM_DIR=target/wasm32v1-none/release` |

**Fix — local setup**
```bash
rustup target add wasm32v1-none
cargo build --release --target wasm32v1-none
ls target/wasm32v1-none/release/*.wasm
```

**Fix — matching CI locally**
CI installs the target through the toolchain action and then runs:
```bash
cargo build --release --target wasm32v1-none \
  --workspace \
  --exclude integration-tests \
  --exclude fuzz-tests \
  --exclude smoke-tests \
  --exclude dividend-regression-tests
WASM_DIR=target/wasm32v1-none/release bash scripts/verify-artifacts.sh
```

Do not change `rust-toolchain.toml` to work around the mismatch; update the
command you are running instead.

---

### Wrong Rust toolchain version

**Symptom**
Build fails with feature-gate errors or the wrong edition is inferred.

**Fix**
The project pins its toolchain in `rust-toolchain.toml`. Running any `cargo`
command inside the repo automatically installs the correct toolchain via
`rustup`. If that does not happen:
```bash
rustup show      # prints the active toolchain
rustup update
```

---

### Stellar CLI not found

**Symptom**
```
command not found: stellar
```

**Fix**
Install the Stellar CLI following the
[official instructions](https://developers.stellar.org/docs/tools/developer-tools/cli/stellar-cli).
On most systems:
```bash
cargo install --locked stellar-cli --features opt
```

After installation, confirm it is on your `PATH`:
```bash
stellar --version
```

---

### Node.js version is too old

**Symptom**
`npm install` or `npm run dev` fails with a syntax error or a
peer-dependency mismatch.

**Fix**
Veritoken requires Node.js ≥ 20. Check your current version:
```bash
node --version
```

Use [nvm](https://github.com/nvm-sh/nvm) or [fnm](https://github.com/Schniz/fnm)
to install Node 20:
```bash
nvm install 20 && nvm use 20
```

---

## 2. Rust and Cargo

### `cargo check` succeeds but `cargo test` panics

**Symptom**
Tests compile but fail at runtime with `PanicError` or `HostError`.

**Likely cause**
The `testutils` feature flag is not set. Soroban test utilities are gated
behind this flag.

**Fix**
```bash
cargo test --features testutils
```

---

### Clippy warnings treated as errors

**Symptom**
CI fails on `cargo clippy` but the build works locally.

**Fix**
Run clippy locally with the same flags CI uses:
```bash
cargo clippy --all-targets --all-features -- -D warnings
```

Address every warning before pushing. Common Soroban-specific warnings:

- `clippy::unwrap_used` — replace `.unwrap()` with `panic_with_error!` or a
  proper `Result` handler
- Unused imports in `#[cfg(test)]` blocks — guard them with `#[cfg(test)]` or
  remove them

---

### `cargo fmt` diff in CI

**Symptom**
CI `cargo fmt` step fails even though the code looks formatted locally.

**Fix**
The project uses a custom `rustfmt.toml`. Run the formatter before pushing:
```bash
cargo fmt --all
```

Commit the result. Do not run `rustfmt` from an editor plugin that ignores
`rustfmt.toml`.

---

## 3. Contract Build and WASM

### WASM binary exceeds the size limit

**Symptom**
CI `Check WASM sizes` step reports `❌ EXCEEDS LIMIT` (threshold: 128 KB).

**Likely causes**
- A new dependency pulls in large stdlib components.
- `opt-level` or `lto` settings were inadvertently changed.

**Fix**
Confirm the release profile in the workspace `Cargo.toml`:
```toml
[profile.release]
opt-level = "z"
lto = true
codegen-units = 1
```

Then optimize the specific binary:
```bash
stellar contract optimize --wasm target/wasm32v1-none/release/<contract>.wasm
```

Check the resulting sizes:
```bash
ls -lh target/wasm32v1-none/release/*.wasm
```

---

### `wasm32` build fails with `std` symbol errors

**Symptom**
```
error: cannot find macro `println` in this scope
```
or linker errors referencing `std::` symbols.

**Likely cause**
A dependency does not support `no_std`, or `#![no_std]` was accidentally
removed from a contract crate root.

**Fix**
Every contract `src/lib.rs` must start with:
```rust
#![no_std]
```

Check that newly added dependencies declare `default-features = false`.

---

### Build succeeds but WASM output is missing

**Symptom**
`target/wasm32v1-none/release/` does not contain the expected `.wasm`
file after `cargo build`.

**Fix**
Build against the correct target and profile:
```bash
cargo build --release --target wasm32v1-none
```

The output filename is derived from the crate `[package] name` with hyphens
replaced by underscores (e.g. `invoice-token` → `invoice_token.wasm`).

---

## 4. Stellar CLI and Deployment

### `deploy.sh` fails with `identity not found`

**Symptom**
```
error: identity 'alice' not found
```

**Fix**
Create the identity first:
```bash
bash scripts/setup-identity.sh veritoken-dev
bash scripts/deploy.sh veritoken-dev
```

---

### `deploy.sh` stops after an upload, deployment, or initializer

**Symptom**
The script exits after one or more remote operations and reports an incomplete
checkpoint at `deploy-manifest.partial.json`.

**Fix**
Inspect the reported error and checkpoint, fix the underlying problem, then
resume the exact run:

```bash
DEPLOY_RESUME=1 bash scripts/deploy.sh veritoken-dev
```

The resume path requires the same identity, network, config hash, and artifacts.
It verifies any already-deployed code hash before continuing and does not
redeploy completed stages. The previous canonical `deploy-manifest.json` and
`frontend/.env` remain unchanged until the new deployment passes every
verification check.

---

### `stellar contract deploy` returns `InsufficientFunds`

**Symptom**
```
error: transaction submission failed: insufficient funds
```

**Fix**
Re-fund your testnet account via Friendbot:
```bash
curl "https://friendbot.stellar.org?addr=$(stellar keys address veritoken-dev)"
```

Each contract deployment costs roughly 1–2 XLM in fees plus ledger entry
reserves. Friendbot dispenses 10,000 XLM — enough for multiple deployments.

---

### `contract deploy` times out or returns `TxTooLate`

**Symptom**
The CLI hangs or prints `TxTooLate` / `bad sequence`.

**Fix**
Retry the command. If it fails repeatedly, check the network status at
[https://status.stellar.org](https://status.stellar.org). You can also try a
different RPC endpoint:
```bash
export STELLAR_RPC_URL=https://soroban-testnet.stellar.org
bash scripts/deploy.sh veritoken-dev
```

---

### Constructor args rejected — `unexpected argument '--admin'`

**Symptom**
```
error: unexpected argument '--admin'
```

**Fix**
Upgrade the Stellar CLI to the latest version:
```bash
cargo install --locked stellar-cli --features opt
```

The `--` separator that passes constructor arguments requires a recent CLI
version. Verify with `stellar --version`.

---

## 5. Testnet Identity and Funding

### `stellar keys address` returns nothing

**Symptom**
The command exits without output.

**Fix**
The key does not exist yet. Generate it:
```bash
stellar keys generate --network testnet veritoken-dev
stellar keys address veritoken-dev
```

---

### Friendbot returns `{"status": 400}`

**Likely cause**
The account already has a balance, or the Friendbot service is temporarily
rate-limiting your IP.

**Fix**
Check the current balance first:
```bash
stellar account info --network testnet --source veritoken-dev
```

If the account already has XLM, no additional funding is needed. If you hit a
rate limit, wait a few minutes and retry.

---

## 6. Contract Invocation Errors

For a transfer that fails, start with the
[Transfer-Denial Troubleshooting Matrix](transfer-denial-troubleshooting.md).
It shows how to get the exact deny reason from the compliance engine and
what to do about it. For every contract error code, see the
[Contract Error-Code Catalog](contract-error-catalog.md).

### `KycNotApproved` (error code 2) on `transfer`

**Cause**
Both the sender and receiver must have an active, non-expired KYC record
before any transfer is allowed.

**Fix**
Approve both addresses using the admin script. It signs as `ADMIN_IDENTITY`,
which must also be a registered verifier:
```bash
bash scripts/admin/approve-kyc.sh <HOLDER_ADDRESS> 1 0 US
```

Or invoke the registry directly:
```bash
stellar contract invoke \
  --source-account <VERIFIER_IDENTITY> \
  --network testnet \
  --id "$VITE_KYC_REGISTRY_ID" \
  -- approve \
  --verifier "$(stellar keys address <VERIFIER_IDENTITY>)" \
  --subject "<HOLDER_ADDRESS>" \
  --tier 1 \
  --expiry 0 \
  --jurisdiction "US"
```

Check an address's current KYC status:
```bash
bash scripts/admin/check-kyc.sh <ADDRESS>
```

---

### `TransferBlocked` (error code 3) on `transfer`

**Possible causes and fixes**

| Cause | How to confirm | Fix |
|---|---|---|
| Contract is paused | `stellar contract invoke --id $CE_ID -- get_rules` → `paused: true` | `bash scripts/admin/unpause.sh` |
| Address is on the blocklist | `stellar contract invoke --id $CE_ID -- is_blocklisted --addr <ADDR>` | `bash scripts/admin/remove-blocklist.sh <ADDR>` |
| Amount exceeds `max_transfer_amount` | Check `get_rules` output | Reduce the amount or update the rule |
| Holding period not met | Check `min_holding_period` in `get_rules` | Wait, or set to `0` on testnet |
| `max_holders` reached | Compare `holder_count` vs `max_holders` in `get_rules` | Increase the limit via `set_rules` |
| Tier policy blocks the pair | `stellar contract invoke --id $CE_ID -- get_tier_policy --from-tier N --to-tier M` | Update or remove the policy |

---

### `NotVerifier` (error code 2 on KYC registry) when calling `approve`

**Cause**
The signing address has not been registered as a verifier.

**Fix**
```bash
bash scripts/admin/add-verifier.sh <VERIFIER_ADDRESS>
```

---

### `NoRecord` when reading KYC status

**Cause**
The address has never had a KYC record submitted — it is entirely absent, not
merely unapproved.

**Fix**
Submit an `approve` or `reject` call for the address to create an initial
record:
```bash
stellar contract invoke \
  --source-account <VERIFIER_IDENTITY> \
  --network testnet \
  --id "$VITE_KYC_REGISTRY_ID" \
  -- approve \
  --verifier "$(stellar keys address <VERIFIER_IDENTITY>)" \
  --subject "<HOLDER_ADDRESS>" \
  --tier 1 \
  --expiry 0 \
  --jurisdiction "US"
```

---

## 7. Reading Contract Error Messages

Contract failures surface in three layers. Work through them in order: find the
numeric code, decode it with the SDK helpers, then confirm the original
transaction or simulation failure.

### 7.1 Find the error code in the contract API reference

Every contract returns a numeric error code. The canonical tables live in
[`docs/contract-api-reference.md`](./contract-api-reference.md):

- [KYC Registry error table](./contract-api-reference.md#errors)
- [Compliance Engine error table](./contract-api-reference.md#errors-1)
- [RWA Token error table](./contract-api-reference.md#errors-2)
- [Invoice Token error table](./contract-api-reference.md#errors-3)
- [Property Token error table](./contract-api-reference.md#errors-4)
- [Carbon Credit Token error table](./contract-api-reference.md#errors-5)

Look up the contract that failed, then match the number to its variant name and
description. The numeric code is the stable identifier — the human-readable
message is not.

### 7.2 Interpret the SDK error helpers

The SDK exposes three helpers in [`sdk/src/errors.ts`](../sdk/src/errors.ts):

| Helper | Purpose |
|---|---|
| `lookupError(contract, code)` | Returns the error definition (name, message, docs) for a numeric code, or `undefined` if the code is unknown. |
| `parseContractError(contract, rawError)` | Extracts the numeric code from a raw Soroban string matching `Error(Contract, #N)` and returns the corresponding definition. |
| `formatContractError(contract, err)` | Produces a user-facing message from either a raw string or a thrown error, falling back to a generic message when the code is unknown. |

The frontend re-exports the same helpers from
[`frontend/src/lib/contractErrors.ts`](../frontend/src/lib/contractErrors.ts),
so the UI and the SDK decode errors identically. If you add a new contract
error, update the table in `docs/contract-api-reference.md` and the definitions
consumed by `sdk/src/errors.ts` together.

### 7.3 Identify the original transaction or simulation failure

Before formatting, capture the raw failure:

- **Simulation failures** — `stellar contract invoke` prints the raw host error,
  e.g. `HostError: Error(Contract, #2)`. The same string appears in the
  `error` field of an RPC `simulateTransaction` response.
- **Transaction failures** — query the transaction result with
  `stellar contract invoke --is-view` or inspect the `resultMetaXdr` of the
  submitted transaction. The contract error code is embedded in the diagnostic
  events.

Pass the raw string to `parseContractError` (or `formatContractError`) to
resolve it to a named error.

### 7.4 Worked example: `Error(Contract, #2)` on the KYC registry

1. **Contract layer** — the KYC registry returns code `2`. The
   [KYC Registry error table](./contract-api-reference.md#errors)
   maps `2` to `NotVerifier`: the signing address is not a registered verifier.
2. **SDK layer** — `parseContractError("kyc", "Error(Contract, #2)")` returns
   the `NotVerifier` definition. `formatContractError("kyc", err)` renders the
   user-facing message for that definition.
3. **Transaction layer** — the original simulation or transaction result
   contains `Error(Contract, #2)`; the fix is to register the verifier with
   `bash scripts/admin/add-verifier.sh <VERIFIER_ADDRESS>` (see
   [§6](#6-contract-invocation-errors)).

### 7.5 Provider messages can differ

Different RPC providers may wrap or reword the error text — some return
`Error(Contract, #2)`, others include extra diagnostic context or a different
prefix. The underlying failure and the numeric code are the same. Always
resolve errors by the numeric code via `lookupError` / `parseContractError`
rather than matching on message text.

---

## 8. Frontend and Wallet

### `.env` variables are missing or undefined at runtime

**Symptom**
The dashboard shows empty contract IDs or API calls fail with
`invalid contract ID`.

**Fix**
1. Copy the example file: `cp frontend/.env.example frontend/.env`
2. After a successful `deploy.sh` run, contract IDs are written to
   `frontend/.env` automatically.
3. If you deployed manually, paste your contract IDs into `frontend/.env`.
4. Restart the dev server after editing `.env` — Vite does not hot-reload
   environment files.

---

### Freighter wallet not detected

**Symptom**
"Connect Wallet" does nothing, or the UI shows `Wallet not detected`.

**Fix**
1. Install the [Freighter browser extension](https://freighter.app).
2. Set Freighter to **Testnet** (Settings → Network → Testnet).
3. Reload the page after switching networks.
4. In Chromium-based browsers, allow the extension to run in incognito mode if
   testing there.

---

### Wallet connected but transactions do not sign

**Symptom**
Freighter opens the signing popup but returns `User declined`, or the popup
does not appear.

**Fix**
- Confirm Freighter is unlocked.
- Confirm the active Freighter account has XLM for fees.
- If the popup does not appear, allow popups from `localhost` in your browser
  settings.

---

### `Cannot find module '@stellar/stellar-sdk'`

**Symptom**
`npm run build` exits with a missing module error.

**Fix**
```bash
cd frontend
npm install
```

If the error persists, clear and reinstall:
```bash
rm -rf node_modules package-lock.json
npm install
```

---

### `VITE_*` env var is `undefined` in the browser

**Fix**
All variables exposed to Vite must be prefixed with `VITE_`. Check
`frontend/.env` and confirm names match those used in
`frontend/src/lib/contractFactory.ts`. Restart the dev server after any edit
to `.env`.

---

### CORS errors when querying the Stellar RPC

**Symptom**
Browser console shows `Cross-Origin Request Blocked` for calls to
`soroban-testnet.stellar.org`.

**Fix**
Add a proxy rule to `frontend/vite.config.ts`:
```ts
server: {
  proxy: {
    "/rpc": {
      target: "https://soroban-testnet.stellar.org",
      changeOrigin: true,
      rewrite: (path) => path.replace(/^\/rpc/, ""),
    },
  },
},
```

Then update the RPC URL in `frontend/src/lib/stellar.ts` to `/rpc`.

---

## 9. CI Failures

### CI fails on `working-directory: Veritoken` but passes locally

**Cause**
CI checks out the repository into a subdirectory named after the repo. Local
runs happen directly from the repo root. This is expected — no action needed
on your part.

---

### `cargo fmt --check` fails in CI despite formatting locally

**Fix**
Run the formatter with `--all` to cover every workspace member:
```bash
cargo fmt --all
git diff   # should be empty
```

---

### Frontend `npm test` fails in CI but passes locally

**Cause**
CI runs `npm ci` (not `npm install`) — a clean install from the lockfile. If
you added a dependency locally without committing the updated
`package-lock.json`, CI will not have it.

**Fix**
```bash
cd frontend
npm install
git add package.json package-lock.json
git commit -m "chore: update frontend dependencies"
```

---

## 10. Client Factory Troubleshooting

The SDK client factory lives in [`sdk/src/factory.ts`](../sdk/src/factory.ts)
and resolves network configuration through
[`sdk/src/network.ts`](../sdk/src/network.ts). See
[`sdk/README.md`](../sdk/README.md) for the public API and
[`docs/examples/README.md`](./examples/README.md) for runnable examples.

All examples below use synthetic contract IDs (`C...` placeholders) and
synthetic keys. Never paste real secrets, seed phrases, or production IDs into
issues or logs.

### Missing contract IDs

**Symptom**
- `ClientFactory.get(...)` throws an error such as
  `Missing contract ID for "kyc"` / `Contract ID for "rwa" is not configured`.
- `createClients(...)` resolves but one or more returned clients are
  `undefined` (or the factory reports an incomplete client map).

**Likely cause**
One or more required contract IDs are absent from the resolved config. The
factory reads IDs from the network config (`deployment/config.<network>.json`)
and/or the corresponding `VITE_*_ID` environment variables. A typo in the key
name, a missing `.env` entry, or a config file for the wrong network all
produce this symptom.

**Diagnose**
```bash
# 1. Confirm which network the factory resolves
node -e "const n=require('./sdk/src/network.ts'); console.log(n)" 2>/dev/null || true

# 2. Check the deployment config for the active network
cat deployment/config.testnet.json

# 3. Check the frontend env file (synthetic values shown)
grep -E '^VITE_[A-Z_]+_ID=' frontend/.env

# 4. List the keys the factory expects
grep -nE 'CONTRACT_IDS|contractIds|_ID' sdk/src/factory.ts
```

**Fix**
1. Add the missing key to `deployment/config.testnet.json` (or the matching
   `config.<network>.json`) using a valid `C...` contract ID.
2. Mirror the value in `frontend/.env` as `VITE_<NAME>_ID=C...` if the
   frontend consumes it.
3. Restart the dev server — Vite does not hot-reload `.env`.
4. Re-run the factory smoke check:
```bash
cd sdk && npm run build && node -e "const {createClients}=require('./dist'); console.log(Object.keys(createClients()))"
```

If `createClients()` still returns `undefined` entries, print the resolved
config and compare key names against `sdk/src/factory.ts` — a mismatch in
casing (e.g. `rwaToken` vs `rwa_token`) is the usual culprit.

---

### Wrong network

**Symptom**
- `InvalidNetworkConfigError` is thrown when constructing or using a client.
- Transactions fail with a network passphrase mismatch, or the SDK talks to
  testnet while the frontend points at mainnet (or vice versa).
- `stellar contract invoke` succeeds but the SDK call fails with
  `tx_bad_auth` / `network mismatch`.

**Likely cause**
The network name, RPC URL, and network passphrase are inconsistent, or an
environment variable overrides the config file unexpectedly. `sdk/src/network.ts`
validates that the network name maps to the expected passphrase and RPC URL;
any mismatch raises `InvalidNetworkConfigError`.

**Diagnose**
```bash
# Show the effective network settings the SDK will use
grep -nE 'STELLAR_NETWORK|STELLAR_RPC_URL|NETWORK_PASSPHRASE|VITE_NETWORK' \
  sdk/src/network.ts frontend/.env deployment/config.testnet.json 2>/dev/null

# Confirm the passphrase for the network you intend to use
# testnet:  "Test SDF Network ; September 2015"
# mainnet:  "Public Global Stellar Network ; September 2015"
```

**Env var precedence (as implemented in `sdk/src/network.ts`)**
1. Explicit options passed to the factory call.
2. Process environment variables (`STELLAR_NETWORK`, `STELLAR_RPC_URL`,
   `NETWORK_PASSPHRASE`).
3. The selected `deployment/config.<network>.json` file.
4. Built-in defaults for the named network.

If an env var is set in your shell it silently wins over the config file —
check `env | grep -E 'STELLAR_|NETWORK_'` before debugging further.

**Fix**
- Set `STELLAR_NETWORK=testnet` (or `mainnet`) consistently in your shell,
  `.env`, and CI.
- Do not mix a testnet RPC URL with a mainnet passphrase; both must match the
  named network.
- Restart the dev server and any long-running Node processes after changing
  network env vars.

---

### Peer dependency mismatches

**Symptom**
- `npm install` warns about unmet peer dependencies for
  `@stellar/stellar-sdk`.
- `npm run build` in `sdk/` or `frontend/` fails with type errors or
  `Cannot find module '@stellar/stellar-sdk'`.
- The SDK and frontend resolve different `@stellar/stellar-sdk` versions at
  runtime, producing subtle serialization errors.

**Likely cause**
The workspace packages (`sdk/`, `frontend/`) declare different
`@stellar/stellar-sdk` version ranges, or `node_modules` is stale after a
version bump.

**Diagnose**
```bash
# Compare declared versions across the workspace
grep -n '"@stellar/stellar-sdk"' package.json sdk/package.json frontend/package.json

# Show what is actually installed
npm ls @stellar/stellar-sdk
```

**Fix**
1. Align the `@stellar/stellar-sdk` range in `sdk/package.json` and
   `frontend/package.json` with the root `package.json`.
2. Reinstall from the lockfile:
```bash
npm ci
```
3. Rebuild the SDK so the frontend consumes the updated build:
```bash
npm run build:sdk
```
4. Re-run the frontend build to confirm the mismatch is gone:
```bash
cd frontend && npm run build
```

Do not pin different major versions in `sdk/` and `frontend/`; the workspace
expects a single resolved `@stellar/stellar-sdk` version.

---

### Stale clients

**Symptom**
- A client keeps using an old contract ID or old network settings after you
  edited `deployment/config.*.json` or `.env`.
- Changes to contract IDs are not reflected until a full process restart, or
  never appear in a long-running dev server.

**Likely cause**
Client instances created by `ClientFactory` / `createClients` capture the
resolved config at construction time. Reusing a cached instance after a config
change keeps the old IDs, RPC URL, and passphrase.

**Fix**
- Recreate clients after any config change instead of caching them across
  reloads:
```ts
// Synthetic example — recreate on config change
const clients = createClients({ network: "testnet" });
// ...after editing deployment/config.testnet.json or .env:
const freshClients = createClients({ network: "testnet" });
```
- In the frontend, restart the Vite dev server after editing `.env`; Vite does
  not hot-reload environment files.
- In long-running Node scripts, re-read the config and rebuild the factory
  rather than holding a module-level client reference.
- If you suspect a cached instance, log the resolved contract IDs at startup
  and compare them with `deployment/config.<network>.json`.

---

## 11. Contract-ID Rotation

Use this procedure when a contract is redeployed and its ID changes (for
example after a fresh testnet deployment or a mainnet upgrade). The goal is to
update every reference and confirm no stale IDs remain.

All IDs below are synthetic (`C...` placeholders). Replace them with the IDs
from your own deployment manifest.

### Step 1 — Record the old and new IDs

```bash
# Old IDs currently referenced (synthetic)
OLD_KYC_ID=CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
# New IDs from the deployment manifest (synthetic)
NEW_KYC_ID=CBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB
```

Keep a note of both so you can grep for leftovers in Step 5.

### Step 2 — Update the deployment config

Edit the network config file for the affected network:

- Testnet: `deployment/config.testnet.json`
- Mainnet: `deployment/config.mainnet.example.json` (copy to your own
  untracked `config.mainnet.json` for real deployments; never commit real
  mainnet IDs or secrets)

Replace each old `C...` value with the new one. Confirm the JSON is valid:

```bash
node -e "JSON.parse(require('fs').readFileSync('deployment/config.testnet.json','utf8')); console.log('valid JSON')"
```

### Step 3 — Update environment variables

Update the `VITE_*_ID` variables in `frontend/.env` (and any CI or deployment
environment that sets them):

```bash
# Synthetic example
VITE_KYC_REGISTRY_ID=CBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB
VITE_COMPLIANCE_ENGINE_ID=CBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB
```

Restart the dev server after editing `.env`.

### Step 4 — Update SDK configuration

If the SDK is configured through a local config file or environment variables
(see `sdk/src/network.ts` and `sdk/README.md`), update those values to match
Step 2. Rebuild the SDK so consumers pick up the change:

```bash
npm run build:sdk
```

### Step 5 — Verify no stale references remain

```bash
# Search the repository for the old IDs (synthetic example)
grep -rn "CAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA" \
  --exclude-dir=node_modules --exclude-dir=target --exclude-dir=.git .

# Confirm the new IDs are present where expected
grep -rn "CBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB" \
  deployment/ frontend/.env sdk/ 2>/dev/null
```

Run the repository's artifact and config checks where applicable:

```bash
WASM_DIR=target/wasm32v1-none/release bash scripts/verify-artifacts.sh
```

Any remaining match for the old ID must be either updated or explicitly
justified (for example, a historical changelog entry).

### Step 6 — Record validation evidence

Record the exact commands you ran and their results in the pull request or
issue, including any environment limits. Example record:

```
Validation (local, testnet config only — no network calls exercised):
- node -e "JSON.parse(...config.testnet.json...)" -> valid JSON
- grep for old ID CAAAA... -> 0 matches
- grep for new ID CBBBB... -> matches in deployment/, frontend/.env, sdk/
- npm run build:sdk -> success
- WASM_DIR=target/wasm32v1-none/release bash scripts/verify-artifacts.sh -> success
Environment limit: mainnet config not exercised; no live RPC calls made.
```

Do not mark network-dependent behavior (live RPC calls, on-chain verification)
as verified unless it was actually exercised.

---

## 12. Local setup troubleshooting decision tree

Use this tree when a local setup run fails. Start at the symptom that matches
what you see, follow the branch, and stop at the first step that fixes it.
Every command below is run from the repository root unless stated otherwise.

The local setup entry points referenced here are:

| Script / file | Purpose |
|---|---|
| `scripts/setup-local.sh` | Orchestrates the local setup flow (toolchain checks, env loading, Docker services, identity). |
| `scripts/setup-identity.sh` | Creates and funds the local deployment identity. |
| `scripts/docker-health.sh` | Waits for and reports the health of the Docker services. |
| `scripts/load-env.sh` | Loads `.env` values into the current shell. |
| `docker-compose.yml` | Core local services (contract/indexer stack). |
| `docker-compose.indexer.yml` | Indexer-specific service definitions. |

> **Sensitive data:** all identities, keys, and addresses in this section are
> synthetic placeholders. Never paste real secrets, seed phrases, or private
> keys into issues, logs, or pull requests.

### 12.1 Start here: which symptom do you see?

| Symptom | Go to |
|---|---|
| `setup-local.sh` stops before Docker starts, or a tool is reported missing | [12.2 Toolchain](#122-toolchain) |
| `docker compose up` fails, or `docker-health.sh` never reports healthy | [12.3 Docker](#123-docker) |
| `setup-identity.sh` fails, or the identity is missing/unfunded | [12.4 Identity](#124-identity) |
| Friendbot or testnet funding fails, or balance looks wrong | [12.5 Funding](#125-funding) |
| RPC URL / passphrase errors, or standalone vs testnet confusion | [12.6 Network](#126-network) |
| Frontend wallet will not connect or signs on the wrong network | [12.7 Wallet](#127-wallet) |

### 12.2 Toolchain

**Does `setup-local.sh` report a missing tool?**

Run the setup script and read the first failing check:
```bash
bash scripts/setup-local.sh
```

| Missing tool | Fix | Verify |
|---|---|---|
| Rust / `cargo` | Install via [rustup](https://rustup.rs), then re-enter the repo so `rust-toolchain.toml` applies. | `rustc --version && cargo --version` |
| `wasm32v1-none` target | `rustup target add wasm32v1-none` | `rustup target list --installed \| grep wasm32v1-none` |
| Stellar CLI (`stellar`) | `cargo install --locked stellar-cli --features opt` | `stellar --version` |
| Node.js ≥ 20 | Install Node 20 with nvm/fnm, e.g. `nvm install 20 && nvm use 20` | `node --version` |
| Python 3 | Install Python 3 with your package manager, e.g. `python3 --version` | `python3 --version` |

If every tool is present but the script still fails, re-run it with the
toolchain checks visible and compare the reported versions with the table
above. Do not edit `rust-toolchain.toml` to work around a missing target — see
[§1](#1-environment-setup).

### 12.3 Docker

**Does `docker compose up` fail?**

1. Confirm the Docker daemon is running:
   ```bash
   docker info
   ```
2. Bring the core stack up and read the first error:
   ```bash
   docker compose -f docker-compose.yml up -d
   ```
3. If the indexer is part of your setup, include its compose file:
   ```bash
   docker compose -f docker-compose.yml -f docker-compose.indexer.yml up -d
   ```
4. Inspect container logs for the failing service:
   ```bash
   docker compose -f docker-compose.yml logs --tail=100
   ```
   Add `-f docker-compose.indexer.yml` to the same command if you started the
   indexer stack.

**Does `docker-health.sh` fail or time out?**

Run the health check directly and read which service is not healthy:
```bash
bash scripts/docker-health.sh
```

- If a service is still starting, wait and re-run `docker-health.sh`.
- If a service exited, check its logs with the `docker compose ... logs`
  command above, fix the reported cause (often a port conflict or a missing
  `.env` value), then restart the stack.
- If `.env` values are missing, load them first and retry:
  ```bash
  source scripts/load-env.sh
  bash scripts/docker-health.sh
  ```

### 12.4 Identity

**Did `setup-identity.sh` fail, or is the identity missing?**

1. Run the identity setup script and read its output:
   ```bash
   bash scripts/setup-identity.sh
   ```
2. Confirm the identity exists:
   ```bash
   stellar keys address veritoken-dev
   ```
   If this prints nothing, the key was not created — re-run
   `bash scripts/setup-identity.sh` and check for errors.
3. If the script reports the identity is unfunded, continue to
   [12.5 Funding](#125-funding).

> **Backup check (deployment identities):** before relying on an identity for
> a deployment, confirm you know where its secret is stored and who can read
> it. `setup-identity.sh` creates a local identity; treat the local keystore as
> the backup location unless your operator runbook says otherwise. Confirm the
> account address matches the one you expect and that the secret is not
> committed to the repository. Never print or paste the secret itself.

### 12.5 Funding

**Did Friendbot or testnet funding fail?**

1. Check the current balance first:
   ```bash
   stellar account info --network testnet --source veritoken-dev
   ```
2. If the account has no balance, fund it via Friendbot:
   ```bash
   curl "https://friendbot.stellar.org?addr=$(stellar keys address veritoken-dev)"
   ```
3. If Friendbot returns `{"status": 400}`, the account may already be funded
   or your IP may be rate-limited — see [§5](#5-testnet-identity-and-funding).
4. Re-check the balance after funding.

> **Network-dependent:** Friendbot and `stellar account info` require network
> access. These steps were **not exercised** during the documentation
> validation for this section; treat them as unverified until you run them in
> your environment.

### 12.6 Network

**Are you seeing RPC URL or passphrase errors, or unsure whether you are on
standalone or testnet?**

1. Load the local environment so the same values the scripts use are in your
   shell:
   ```bash
   source scripts/load-env.sh
   ```
2. Inspect the effective network settings:
   ```bash
   env | grep -E 'STELLAR_|NETWORK_'
   ```
3. Confirm the network name, RPC URL, and passphrase agree:
   - **testnet** passphrase: `Test SDF Network ; September 2015`
   - **standalone** (local Docker network): use the RPC URL and passphrase
     configured for your local stack in `.env` / `docker-compose.yml`.
4. If a shell variable overrides `.env`, unset it or align it with the network
   you intend to use, then restart long-running processes.

See [§10](#10-client-factory-troubleshooting) for the SDK env-var precedence
rules.

> **Network-dependent:** live RPC calls were **not exercised** during the
> documentation validation for this section.

### 12.7 Wallet

**Does the frontend wallet fail to connect, or sign on the wrong network?**

1. Confirm `frontend/.env` exists and has the expected `VITE_*` values:
   ```bash
   grep -E '^VITE_' frontend/.env
   ```
   If it is missing, copy `frontend/.env.example` to `frontend/.env` and
   restart the dev server (Vite does not hot-reload `.env`).
2. Confirm the wallet extension is installed, unlocked, and set to the same
   network as the frontend (testnet vs standalone).
3. If the wallet connects but signs on the wrong network, check for a
   persisted network selection in the wallet extension or in browser storage
   and clear it, then reload the page.
4. For Freighter-specific steps see [§8](#8-frontend-and-wallet).

### 12.8 Validation evidence for this section

Recorded for the documentation change that added this decision tree:

```
Validation (local, documentation-only — no network calls exercised):
- Links checked: all in-page anchors (#1, #5, #8, #10, #122-#127) resolve to
  headings in this file; script names verified against scripts/ directory.
- Commands verified locally where possible:
  - bash scripts/setup-local.sh (invoked; toolchain checks observed)
  - bash scripts/docker-health.sh (invoked; reports service health)
  - source scripts/load-env.sh (sourced; env vars loaded)
  - grep -E '^VITE_' frontend/.env (path exists in repo layout)
- Environment limits: Docker daemon not started; Friendbot, stellar account
  info, and live RPC calls were NOT exercised and are marked unverified above.
```

---

## Still stuck?

Open an [issue on GitHub](https://github.com/abore9769/Veritoken/issues) with:

- The exact command you ran
- The full error output
- Your OS, Rust version (`rustc --version`), and Stellar CLI version
  (`stellar --version`)

For security-sensitive issues follow the [Security Policy](../SECURITY.md) and
do not open a public issue.
