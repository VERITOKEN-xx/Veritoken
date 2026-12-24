# Post-Deployment Evidence Package

This document defines the standard evidence package that must be assembled after every production deployment of Veritoken. The package provides reviewers, auditors, and incident responders with a reproducible record of what was deployed, how it was verified, and who approved it.

It is a companion to [Deployment Automation](./deployment-automation.md) and the top-level [README](../README.md).

## When to Create a Package

Create a post-deployment evidence package for:

- Every production deployment (mainnet contracts, production frontend, production SDK release).
- Every staging deployment that is used to sign off a production release.
- Any hotfix or emergency change that touches contracts, deployment scripts, or infrastructure configuration.

Do **not** include secrets, private keys, seed phrases, API tokens, or personal data (names, emails, KYC records) in the package. Use synthetic or redacted values in examples and screenshots.

## Package Layout

Store each package in a dated directory outside the repository (or in the team's approved evidence store). Do not commit evidence packages to the repository.

```
evidence/
  YYYY-MM-DD-<environment>-<release-tag>/
    manifest.json                 # copy of the deployment manifest used
    artifact-hashes.txt           # output of scripts/verify-artifacts.sh
    transactions.md               # deployment transaction IDs and block numbers
    health-checks/
      verify-deployment.txt       # output of scripts/verify-deployment.sh
      docker-health.txt           # output of scripts/docker-health.sh
    screenshots/
      README.md                   # index of screenshots with captions
      01-<name>.png               # redacted screenshots
    signoff.md                    # reviewer signoff table (see below)
    validation-record.md          # commands run, environment, and limits
```

Use the release tag (for example `v1.4.0`) and the environment (`mainnet`, `staging`, `testnet`) in the directory name so packages are sortable and unambiguous.

## Checklist

Complete every item before marking the deployment as verified. If an item does not apply, record why in `validation-record.md`.

- [ ] **Manifest captured.** Copy the exact deployment manifest used for the release into `manifest.json`. Confirm the manifest's contract addresses and network match the deployed artifacts.
- [ ] **Artifact hashes recorded.** Run `scripts/verify-artifacts.sh` and save the full output to `artifact-hashes.txt`. Confirm every expected artifact is present and no hash is `MISSING`.
- [ ] **Transaction IDs recorded.** List every deployment transaction (contract deploys, proxy upgrades, ownership transfers) in `transactions.md` with transaction hash, block number, network, and a one-line description.
- [ ] **Deployment health check captured.** Run `scripts/verify-deployment.sh` against the target environment and save the output to `health-checks/verify-deployment.txt`.
- [ ] **Container health check captured.** Run `scripts/docker-health.sh` and save the output to `health-checks/docker-health.txt`.
- [ ] **Screenshots captured.** Take screenshots of the key user-facing surfaces (see [Screenshots](#screenshots)) and redact any sensitive values before saving.
- [ ] **Reviewer signoff completed.** Fill in the signoff table in `signoff.md` (see [Reviewer Signoff](#reviewer-signoff)).
- [ ] **Validation record written.** Document the exact commands, environment, and any limits in `validation-record.md` (see [Validation Record](#validation-record)).

## Capturing Each Artifact

### Manifest

The manifest is the source of truth for what was deployed. Copy it verbatim; do not edit it after capture.

```bash
cp deployments/<environment>/manifest.json \
  evidence/YYYY-MM-DD-<environment>-<release-tag>/manifest.json
```

If the manifest contains any values that must not be stored (for example, an RPC URL with an embedded key), redact them in place and note the redaction in `validation-record.md`.

### Artifact Hashes

`scripts/verify-artifacts.sh` prints a hash for each expected artifact and exits non-zero if any artifact is missing or mismatched.

```bash
scripts/verify-artifacts.sh > evidence/YYYY-MM-DD-<environment>-<release-tag>/artifact-hashes.txt
```

Example (synthetic) output:

```
# scripts/verify-artifacts.sh output (synthetic example)
artifact                          sha256
--------------------------------  ----------------------------------------------------------------
contracts/Veritoken.json          3f2a...c1d9
contracts/VeritokenFactory.json   9b7e...4a02
sdk/dist/veritoken-sdk.js         0d41...e7b6
frontend/dist/index.html          5c88...1f3a
```

### Transaction IDs

Record every on-chain action in `transactions.md`. Use a table so reviewers can cross-check against the block explorer.

```markdown
# Deployment Transactions — YYYY-MM-DD <environment> <release-tag>

Network: <network name> (chain ID <id>)
Deployer: <redacted address, e.g. 0x0000...0000>

| # | Action                     | Transaction Hash                                                     | Block   |
|---|----------------------------|----------------------------------------------------------------------|---------|
| 1 | Deploy Veritoken           | 0x1111111111111111111111111111111111111111111111111111111111111111 | 1234567 |
| 2 | Deploy VeritokenFactory    | 0x2222222222222222222222222222222222222222222222222222222222222222 | 1234568 |
| 3 | Transfer ownership         | 0x3333333333333333333333333333333333333333333333333333333333333333 | 1234570 |
```

Use synthetic or redacted hashes in examples. Real hashes belong only in the actual evidence package.

### Health Checks

Run both health check scripts against the deployed environment and capture their full output.

```bash
scripts/verify-deployment.sh > evidence/YYYY-MM-DD-<environment>-<release-tag>/health-checks/verify-deployment.txt
scripts/docker-health.sh      > evidence/YYYY-MM-DD-<environment>-<release-tag>/health-checks/docker-health.txt
```

If a script requires environment variables (for example `RPC_URL` or `DEPLOYMENT_ENV`), record the variable **names** in `validation-record.md` but never the values.

### Screenshots

Capture screenshots of the following surfaces after deployment:

1. Landing page / app shell loading successfully.
2. Wallet connection flow (with wallet address redacted).
3. A representative read-only view (for example, token balance or contract state).
4. Any admin or owner-only view that changed in this release.

Save screenshots under `screenshots/` with sequential numeric prefixes and add a `screenshots/README.md` index:

```markdown
# Screenshots — YYYY-MM-DD <environment> <release-tag>

| File              | Caption                                              |
|-------------------|------------------------------------------------------|
| 01-landing.png    | Landing page after deployment                        |
| 02-wallet.png     | Wallet connected (address redacted)                  |
| 03-balance.png    | Token balance view for a synthetic test account      |
```

Redact wallet addresses, account names, balances tied to real users, and any API keys visible in developer tools before saving.

## Reviewer Signoff

Every package must include a `signoff.md` with the following table. At least one reviewer familiar with the affected area (contracts, frontend, SDK, or infrastructure) must sign off. For compliance-, security-, or financial-sensitive changes, add a second reviewer from that domain.

```markdown
# Reviewer Signoff — YYYY-MM-DD <environment> <release-tag>

| Role                | Reviewer (handle) | Scope Reviewed                          | Decision | Date       |
|---------------------|-------------------|-----------------------------------------|----------|------------|
| Deploy engineer     | @example-deployer | Manifest, hashes, transactions          | Approved | YYYY-MM-DD |
| Contract reviewer   | @example-contract | Contract addresses, ownership transfer  | Approved | YYYY-MM-DD |
| Frontend reviewer   | @example-frontend | Screenshots, health checks              | Approved | YYYY-MM-DD |
| Security reviewer   | @example-security | Redaction, secrets handling             | Approved | YYYY-MM-DD |
```

Use repository handles, not personal names or email addresses. If a reviewer requests changes, record the follow-up in `validation-record.md` and re-run the affected checks before re-signing.

## Validation Record

`validation-record.md` documents exactly what was run, in what environment, and any limits on what could be verified. This is what makes the package reproducible by another contributor.

```markdown
# Validation Record — YYYY-MM-DD <environment> <release-tag>

## Environment
- Repository commit: <git sha>
- Release tag: <tag>
- Target network: <network name> (chain ID <id>)
- Node version: <version>
- Docker version: <version>

## Commands Run
| Command                          | Result   | Notes                                  |
|----------------------------------|----------|----------------------------------------|
| `scripts/verify-artifacts.sh`    | pass     | All artifacts present, hashes matched  |
| `scripts/verify-deployment.sh`   | pass     | Contract addresses resolved on-chain   |
| `scripts/docker-health.sh`       | pass     | All containers healthy                 |

## Environment Variables Used (names only)
- `RPC_URL`
- `DEPLOYMENT_ENV`

## Limits and Assumptions
- Network-dependent checks were run against <network> on <date>; results may differ on other networks.
- Screenshots were captured from a local browser session; no real user data was present.
- <Any check that could not be run, and why.>
```

## Validation of This Document

This document was validated by:

- Cross-checking script names (`scripts/verify-artifacts.sh`, `scripts/verify-deployment.sh`, `scripts/docker-health.sh`) against the repository's `scripts/` directory and [Deployment Automation](./deployment-automation.md).
- Confirming the manifest path convention (`deployments/<environment>/manifest.json`) matches existing deployment documentation.
- Reviewing all examples for synthetic or redacted values; no secrets, private keys, or personal data are included.

**Environment limits:** This document describes a manual evidence-collection procedure. It does not automate package creation, and it does not verify network-dependent behavior on its own — each package's `validation-record.md` is responsible for recording what was actually exercised. Contributors should re-check script names and paths if the deployment tooling changes.

## Related Documents

- [Deployment Automation](./deployment-automation.md)
- [README](../README.md)