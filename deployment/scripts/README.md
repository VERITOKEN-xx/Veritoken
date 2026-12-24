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
| `STELLAR_RPC_URL` | Soroban RPC endpoint |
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
| `STELLAR_RPC_URL` | Soroban RPC endpoint | required |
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
| `STELLAR_RPC_URL` | Soroban RPC endpoint |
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
  pre-deployment go/no-go worksheet, deployment manifest review checklist, and
  deployment resume scenarios (partial deploy, retry, network timeout,
  mismatched manifest, and interrupted verification).
- [`docs/mainnet-canary-playbook.md`](../../docs/mainnet-canary-playbook.md) —
  staged mainnet canary procedure (limited-scope activation, observation,
  signoff, and expansion or rollback) that uses `deploy.ts` and
  `verify-manifest.ts`.
