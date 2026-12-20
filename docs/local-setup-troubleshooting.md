# Local Setup Troubleshooting Decision Tree

Use this guide when bootstrapping Veritoken or getting its local development
stack, identity, network, or wallet ready. Start at the first matching symptom;
the linked guides contain the detailed fixes.

## 1. Which setup path are you using?

- **Local toolchain:** Run `bash scripts/setup-local.sh`. This path needs Rust,
  the Stellar CLI, Node.js 20 or newer, and Python 3. It installs workspace
  dependencies and sets up a testnet identity.
- **Docker:** Run `bash scripts/setup-local.sh --docker` or follow the
  [Docker environment quick start](docker-environment.md#quick-start). This
  starts the standalone Stellar node, contracts toolchain, and frontend. It
  does **not** deploy contracts; `--deploy` is ignored in Docker mode.

If unsure which path to choose, Docker avoids installing the Rust and Node.js
toolchains on the host. Continue below with the symptom you see.

## 2. Setup stops before the application starts

**A required command is missing or the toolchain check fails**

1. Check the installed tools: `cargo --version`, `stellar --version`,
   `node --version`, and `python3 --version`.
2. The local setup requires Node.js 20 or newer and the Rust target
   `wasm32v1-none`. Install a missing tool or target, then rerun the setup.
3. Use [Environment Setup troubleshooting](troubleshooting.md#1-environment-setup)
   for installation guidance and
   [Rust and Cargo troubleshooting](troubleshooting.md#2-rust-and-cargo) for
   build or test failures.

**Dependency installation fails**

- Confirm Node.js is version 20 or newer and rerun `npm install` from the
  repository root.
- For a missing frontend package or a Vite environment variable that appears
  undefined, see [Frontend and Wallet troubleshooting](troubleshooting.md#8-frontend-and-wallet).

## 3. Docker starts, but a service is unhealthy or unavailable

From the repository root, inspect the services and their recent logs:

```bash
docker compose ps
docker compose logs --tail=100 stellar contracts frontend
bash scripts/docker-health.sh
```

- If port 8000 or 5173 is already in use, stop the other service using that
  host port, then retry.
- If the health check names the Stellar node, contracts, or frontend, use the
  matching service logs above and follow the
  [Docker troubleshooting notes](docker-environment.md#troubleshooting).
- To verify the health check's failure-reporting path without Docker or a
  network connection, run `bash scripts/docker-health.sh --self-test`.

The health script checks the Soroban RPC endpoint, the contracts container's
`cargo check`, and the frontend HTTP endpoint. It does not check contract
deployment or the event indexer.

## 4. Identity creation, funding, or deployment fails

**The identity address cannot be found**

From the repository root, run `bash scripts/setup-identity.sh veritoken-dev`,
then confirm it with `stellar keys address veritoken-dev`. The setup identity
script creates or reuses a **testnet** identity and requests funding from
Friendbot. See [Testnet Identity and Funding](troubleshooting.md#5-testnet-identity-and-funding).

**Friendbot or deployment reports insufficient funds**

Check the account on the same network you are deploying to:

```bash
stellar account info --network testnet --source veritoken-dev
```

For a testnet account, retry funding after checking its balance and Friendbot
availability. See the [insufficient funds procedure](troubleshooting.md#stellar-contract-deploy-returns-insufficientfunds)
and [Friendbot troubleshooting](troubleshooting.md#friendbot-returns-status-400).
Do not treat a testnet balance as funding on a different network.

**The identity exists, but deployment cannot find it or stops partway**

- Use the same identity name for setup and deploy:
  `bash scripts/deploy.sh veritoken-dev`.
- For an interrupted deployment, inspect the checkpoint and follow
  [deployment resume troubleshooting](troubleshooting.md#deploysh-stops-after-an-upload-deployment-or-initializer).

### Network caveat

`scripts/setup-identity.sh` currently hard-codes `testnet`. The `--network`
option on `scripts/setup-local.sh` is passed to the optional deploy command; it
does not change identity creation or funding. Docker mode uses a standalone
node and does not deploy contracts automatically. Do not use the testnet
Friendbot steps as standalone-node funding instructions, or reuse contract IDs
from one network on another. For the Docker deployment flow, follow
[Building and Deploying Contracts](docker-environment.md#building-and-deploying-contracts),
which funds the identity through the local node's Friendbot.

## 5. The frontend loads, but contract calls fail

- **The app reports missing contract IDs or shows blank contract data:** check
  that deployment completed, that the five required `VITE_*_ID` values are
  populated in `frontend/.env`, and that the Vite dev server was restarted
  after editing the file. See [Frontend Environment Variables](frontend-environment.md)
  and [Missing contract IDs](troubleshooting.md#missing-contract-ids).
- **RPC errors, invalid passphrase, or transactions sent to the wrong network:**
  check that the app network, RPC URL, passphrase, and contract IDs all refer to
  the same network. Also check the network saved in browser local storage. See
  [Wrong network troubleshooting](troubleshooting.md#wrong-network) and
  [Frontend Environment Variables](frontend-environment.md#network-selection).

## 6. The wallet is missing or will not sign

- **Freighter is not detected:** install or enable its browser extension,
  unlock it, and reload the page. See
  [Freighter wallet troubleshooting](troubleshooting.md#freighter-wallet-not-detected).
- **The signing request is rejected or never appears:** unlock the wallet,
  confirm its account has XLM for fees on the app's network, and allow popups
  from localhost. See
  [Wallet signing troubleshooting](troubleshooting.md#wallet-connected-but-transactions-do-not-sign).
- **The app and wallet show different networks:** select the same network in
  the app and wallet before signing. See the
  [network mismatch guide](network-mismatch-warning.md) and
  [wallet messaging standards](wallet-disconnected-messaging.md).

## Escalation and safe diagnostics

If no branch resolves the problem, report the exact command, complete error
text, operating system, and tool versions (`rustc --version`,
`stellar --version`, `node --version`). Redact secret keys, seed phrases,
private environment values, and personal or KYC data. Start with the issue
link in [Troubleshooting Guide](troubleshooting.md#still-stuck).

## Scope and validation notes

- The commands and branch descriptions above were checked against
  `scripts/setup-local.sh`, `scripts/setup-identity.sh`,
  `scripts/docker-health.sh`, `scripts/deploy.sh`, the compose configuration,
  and the linked troubleshooting pages.
- The testnet identity behavior and Docker `--deploy` limitation are taken
  directly from those scripts. Standalone identity provisioning is not
  implemented by `setup-identity.sh`; the Docker guide uses the standalone
  node's Friendbot, consistent with the repository's E2E setup helper.
- Documentation links and command names were checked by static inspection.
  No live testnet requests, wallet interactions, or Docker services were
  exercised for this document update.
- Existing focused troubleshooting pages remain the source of detailed fixes;
  this decision tree is an entry point, not a replacement for them.
