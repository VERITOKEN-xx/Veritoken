# Deployment Scripts

TypeScript scripts for deploying and verifying Veritoken contracts on Stellar.

## Prerequisites

- Node.js 20+
- A funded Stellar account (secret key)
- Compiled WASM files (run `cargo build --target wasm32v1-none --release` from repo root)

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

## RPC Endpoint Selection

Every script in this directory talks to a single Soroban RPC host, supplied via
`STELLAR_RPC_URL`. The scripts do not read a list of hosts, do not retry across
alternate endpoints, and do not perform their own health checks — they send
requests to the one URL you provide and fail if that host is unreachable or
returns an error. Selection, fallback, health, and privacy considerations for
configured RPC hosts are documented in
[`docs/deployment-automation.md`](../../docs/deployment-automation.md#rpc-endpoint-selection);
read that section before choosing a host for a deployment.

Points to keep in mind when setting `STELLAR_RPC_URL`:

- **Match the network.** `STELLAR_RPC_URL` and `STELLAR_NETWORK_PASSPHRASE`
  must describe the same network. A testnet passphrase with a mainnet RPC host
  (or vice versa) will produce confusing failures or, worse, act on the wrong
  network. The passphrase is not derived from the URL.
- **One host per run.** If you want to fall back to a second host, re-run the
  script with a different `STELLAR_RPC_URL`; there is no built-in failover.
- **Health before deploy.** Confirm the host is healthy (for example with the
  `getHealth` call shown in the local-node example above) before starting a
  deployment, rather than relying on the script to detect it.
- **Privacy.** RPC hosts see the contract IDs, account IDs, and transaction
  payloads you submit. Prefer a host you operate or trust for mainnet work, and
  avoid pasting private endpoints or API keys into issues, logs, or committed
  files. Treat any URL containing credentials as a secret.
- **No secrets in the URL.** Keep API keys and tokens out of `STELLAR_RPC_URL`
  where possible; if a provider requires one, supply it through your shell or
  CI secret store and never commit it.

Synthetic examples (placeholders only — not real endpoints):

```bash
# Local standalone node
STELLAR_RPC_URL="http://localhost:8000/soroban/rpc"

# Public testnet RPC
STELLAR_RPC_URL="https://soroban-testnet.stellar.org"

# Self-hosted or provider endpoint (replace host with your own)
STELLAR_RPC_URL="https://rpc.example.invalid/soroban"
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

The values above are placeholders for illustration only; a real manifest must
contain actual contract IDs and SHA-256 WASM hashes. See the manifest review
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
