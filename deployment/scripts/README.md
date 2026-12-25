# Deployment Scripts

TypeScript scripts for deploying and verifying Veritoken contracts on Stellar.

## Prerequisites

- Node.js 20+
- A funded Stellar account (secret key)
- Compiled WASM files (run `cargo build --target wasm32v1-none --release` from repo root)

## Example Values and Secrets

All example values in this README, in the deployment configs (for example
`deployment/config.testnet.json`), and in the manifest templates are
**synthetic placeholders** for illustration only. They are not real contract
IDs, WASM hashes, account addresses, or network endpoints you should rely on
without review. Replace them with values produced by an actual deployment
before using a manifest for verification or release.

`DEPLOYER_SECRET` (and any other secret key) must **never** be committed to the
repository, pasted into issues or PRs, or stored in config or manifest files.
Supply it only through the environment at run time, or through the GitHub
Secrets described below. The `<your-secret-key>` / `<your-testnet-secret>`
placeholders in the commands below are not valid keys and will fail if used
verbatim.

`verify-manifest.ts` rejects placeholder values (for example `C...` or
`<sha256-hex>`), so an unedited template manifest cannot pass verification.

> **Audited example configurations:** The example deployment configurations
> and manifests in this directory were audited to confirm they contain only
> non-secret, clearly marked placeholder values. To re-run that audit locally,
> see the validation commands recorded in
> [`docs/deployment-automation.md`](../../docs/deployment-automation.md)
> (manifest review checklist) and run `verify-manifest.ts` against any manifest
> you intend to use.

## Setup

```bash
cd deployment/scripts
npm ci
```

## Scripts

### `deploy.ts` — Deploy contracts

Reads the deployment config, uploads WASMs, deploys contracts that have changed
(detected by comparing WASM hashes against an existing manifest), and writes a
manifest JSON with the new contract IDs.

**Environment variables:**

| Variable | Description |
|---|---|
| `DEPLOYER_SECRET` | Stellar secret key of the deployer account |
| `STELLAR_RPC_URL` | Soroban RPC endpoint (see [RPC endpoint selection](#rpc-endpoint-selection)) |
| `STELLAR_NETWORK_PASSPHRASE` | Network passphrase |
| `WASM_DIR` | Directory containing compiled `*.wasm` files |
| `CONFIG_FILE` | Path to the deployment config JSON |
| `MANIFEST_OUT` | Output path for the deployment manifest JSON |

**Run against a local Docker standalone node:**

```bash
# Start the standalone node first
docker run -d -p 8000:8000 --name stellar-local stellar/quickstart:latest --standalone

# Wait for it to become healthy
until curl -s -X POST http://localhost:8000/soroban/rpc \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"getHealth"}' \
  | grep -q '"status":"healthy"'; do sleep 2; done

# Build WASMs
cd ../../
cargo build --target wasm32v1-none --release
cd deployment/scripts

# Deploy
DEPLOYER_SECRET="<your-secret-key>" \
STELLAR_RPC_URL="http://localhost:8000/soroban/rpc" \
STELLAR_NETWORK_PASSPHRASE="Standalone Network ; February 2017" \
WASM_DIR="../../target/wasm32v1-none/release" \
CONFIG_FILE="../config.testnet.json" \
MANIFEST_OUT="../manifests/local-dev.json" \
npx tsx deploy.ts
```

**Run against testnet:**

```bash
DEPLOYER_SECRET="<your-testnet-secret>" \
STELLAR_RPC_URL="https://soroban-testnet.stellar.org" \
STELLAR_NETWORK_PASSPHRASE="Test SDF Network ; September 2015" \
WASM_DIR="../../target/wasm32v1-none/release" \
CONFIG_FILE="../config.testnet.json" \
MANIFEST_OUT="../manifests/testnet-$(git rev-parse HEAD).json" \
npx tsx deploy.ts
```

---

### `check-funded.ts` — Verify deployer account balance

Checks that the deployer account exists and has at least `MIN_BALANCE_XLM` XLM
(default: 10 XLM) before attempting deployment.

**Environment variables:**

| Variable | Description | Default |
|---|---|---|
| `DEPLOYER_SECRET` | Stellar secret key | required |
| `STELLAR_RPC_URL` | Soroban RPC endpoint (see [RPC endpoint selection](#rpc-endpoint-selection)) | required |
| `MIN_BALANCE_XLM` | Minimum required XLM balance | `10` |

**Run locally:**

```bash
DEPLOYER_SECRET="<your-secret>" \
STELLAR_RPC_URL="http://localhost:8000/soroban/rpc" \
npx tsx check-funded.ts
```

---

### `verify-manifest.ts` — Verify deployed contracts

Reads a manifest file and confirms each contract ID is live on-chain and
responds to a `name()` call. It also rejects placeholder values (for example
`C...` or `<sha256-hex>`) so an unedited template manifest cannot pass
verification.

> **Note:** `verify-manifest.ts` checks contract liveness and `name()` only.
> Full code and metadata digest verification (comparing on-chain WASM hashes
> against the manifest `wasm_hash` values) is performed by the deployment
> verification flow described in
> [`docs/deployment-automation.md`](../../docs/deployment-automation.md).

**Environment variables:**

| Variable | Description |
|---|---|
| `MANIFEST_FILE` | Path to the manifest JSON to verify |
| `STELLAR_RPC_URL` | Soroban RPC endpoint (see [RPC endpoint selection](#rpc-endpoint-selection)) |
| `STELLAR_NETWORK_PASSPHRASE` | Network passphrase |

**Run locally:**

```bash
MANIFEST_FILE="../manifests/testnet-abc123.json" \
STELLAR_RPC_URL="https://soroban-testnet.stellar.org" \
STELLAR_NETWORK_PASSPHRASE="Test SDF Network ; September 2015" \
npx tsx verify-manifest.ts
```

**Against local Docker node:**

```bash
MANIFEST_FILE="../manifests/local-dev.json" \
STELLAR_RPC_URL="http://localhost:8000/soroban/rpc" \
STELLAR_NETWORK_PASSPHRASE="Standalone Network ; February 2017" \
npx tsx verify-manifest.ts
```

## Funded-account Budget Worksheet

Use this worksheet to estimate the XLM needed in the deployer account before
running `deploy.ts` on testnet or mainnet. It is a planning aid only: Stellar
fees and base reserves are network parameters that can change, and the figures
below have **not** been verified against live testnet or mainnet at the time of
writing. Confirm current values with the network's fee stats and reserve
requirements before funding a production account.

### Assumptions

- **Base reserve:** 0.5 XLM per entry (account base reserve plus one entry per
  subentry such as a contract data entry or trustline). Treat this as a
  placeholder; check the current network base reserve.
- **Transaction fee:** 100 stroops (0.00001 XLM) per operation at the network
  minimum, with a 10x safety multiplier for surge pricing (0.0001 XLM per
  operation). Actual fees depend on network congestion.
- **Operation count per run** is derived from the deployment config and
  `deploy.ts` flow: one WASM upload per contract whose hash changed, one
  `createContract` deploy per changed contract, and one `initialize` call per
  contract that exposes an initializer. Verification (`verify-manifest.ts`) is
  read-only and costs no fees.
- **`MIN_BALANCE_XLM`** defaults to `10` in `check-funded.ts`; the worksheet
  total must stay above this floor with headroom for retries.
- Figures are synthetic examples for a config with **5 contracts** (5 WASM
  uploads, 5 deploys, 5 initialize calls = 15 operations) and assume a fresh
  deployer account with no existing subentries.

### Estimate (synthetic example, 5 contracts)

| Item | Count | Unit cost (XLM) | Subtotal (XLM) |
|---|---|---|---|
| WASM upload operations | 5 | 0.0001 | 0.0005 |
| Contract deploy operations | 5 | 0.0001 | 0.0005 |
| Initialize call operations | 5 | 0.0001 | 0.0005 |
| Contract data entries (base reserve) | 5 | 0.5 | 2.5 |
| Deployer account base reserve | 1 | 0.5 | 0.5 |
| Retry / surge headroom (2x ops) | 15 | 0.0001 | 0.0015 |
| **Estimated total** | | | **~3.51 XLM** |

Add the `MIN_BALANCE_XLM` floor (default 10 XLM) as a separate check: fund the
account with at least `max(estimated total, MIN_BALANCE_XLM)` plus a buffer for
unexpected retries. For the example above, funding with **15 XLM** leaves
comfortable headroom on testnet; mainnet funding should be reviewed with a
maintainer given the higher cost of mistakes.

### Testnet vs. mainnet notes

- **Testnet:** use the [Stellar Laboratory](https://laboratory.stellar.org/) or
  Friendbot to fund the deployer account. Re-run `check-funded.ts` after
  funding to confirm the balance clears `MIN_BALANCE_XLM`.
- **Mainnet:** fund from an approved treasury source only after the go/no-go
  worksheet in
  [`docs/deployment-automation.md`](../../docs/deployment-automation.md) is
  signed off. Record the funded amount and the fee/reserve values observed at
  deployment time in the deployment record.
- **Re-deploys:** `deploy.ts` skips contracts whose WASM hash is unchanged, so
  incremental runs cost less than a fresh deploy. Budget for the full amount on
  the first run and for upload/deploy operations only on subsequent runs.

### Validation record

- Command used to check the deployer balance before deployment:
  `DEPLOYER_SECRET="<redacted>" STELLAR_RPC_URL="<rpc-url>" npx tsx check-funded.ts`
- Network-dependent fee and reserve figures in this worksheet are **unverified**
  unless a contributor has exercised them on the target network and recorded
  the observed values here.

## Required GitHub Secrets

The CI/CD workflows require these secrets to be set in the GitHub repository:

| Secret | Description |
|---|---|
| `TESTNET_DEPLOYER_SECRET` | Stellar secret key for the testnet deployer account |
| `MAINNET_DEPLOYER_SECRET` | Stellar secret key for the mainnet deployer account |

Secrets are only used in deployment workflows that run on protected branches
(`main`/`master`) or via manual `workflow_dispatch`. PR builds from forks
never have access to these secrets.

## GitHub Environments

The deployment workflows require two [GitHub Environments](https://docs.github.com/en/actions/deployment/targeting-different-deployment-environments/using-environments-for-deployment):

- **`testnet`** — used by the `deploy-testnet.yml` workflow
- **`mainnet`** — used by the `deploy-mainnet.yml` workflow; configure required
  reviewers here to enforce the manual approval gate before mainnet deployments

## Manifest File Format

```json
{
  "schema_version": 1,
  "git_sha": "<40-char git SHA>",
  "network": "testnet",
  "deployed_at": "2024-01-01T00:00:00.000Z",
  "contracts": {
    "kyc_registry": {
      "contract_id": "C...",
      "wasm_hash": "<sha256-hex>",
      "deployed_at": "2024-01-01T00:00:00.000Z",
      "network": "testnet"
    }
  }
}
```

The values above are synthetic placeholders for illustration only; a real
manifest must contain actual contract IDs and SHA-256 WASM hashes produced by a
deployment. `verify-manifest.ts` rejects these placeholder values, so an
unedited template manifest cannot pass verification. See the manifest review
checklist in
[`docs/deployment-automation.md`](../../docs/deployment-automation.md) for the
required fields and how reviewers verify code and metadata digests.

## Related Documentation

- [`docs/deployment-automation.md`](../../docs/deployment-automation.md) —
  pre-deployment go/no-go worksheet, deployment manifest review checklist,
  deployment resume scenarios (partial deploy, retry, network timeout,
  mismatched manifest, and interrupted verification).
- [`docs/mainnet-canary-playbook.md`](../../docs/mainnet-canary-playbook.md) —
  staged mainnet canary procedure (limited-scope activation, observation,
  signoff, and expansion or rollback) that uses `deploy.ts` and
  `verify-manifest.ts`.
