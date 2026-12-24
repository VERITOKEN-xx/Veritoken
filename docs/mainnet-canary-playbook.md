# Mainnet Publish Canary Playbook

This playbook describes how to publish a limited-scope canary deployment to Mainnet, observe it, sign off, and either expand or roll back. It is written for maintainers and reviewers who are already familiar with the repository's build, deploy, and verification scripts.

> **Status:** Operational procedure. Network-dependent steps below have **not** been exercised against Mainnet as part of authoring this document. See [Validation Record](#validation-record) for what was actually run and what remains to be verified by a maintainer with Mainnet access.

## Scope and Assumptions

- The canary targets a **single contract** (or a single contract with a **limited supply / limited mint cap**) before any broader rollout.
- All commands assume the repository root as the working directory unless stated otherwise.
- Scripts referenced here live under `deployment/scripts/` and `scripts/`; see `deployment/scripts/README.md` for their individual contracts.
- Environment variables are read from the process environment or a local `.env` file that is **not** committed. Never commit `.env`, keys, seed phrases, or funded-account secrets.
- All addresses, IDs, and hashes in examples below are **synthetic placeholders** and must be replaced with values from your own deployment output.

## Prerequisites

Complete every item before starting activation. Do not proceed if any item is unchecked.

- [ ] **Funded deployer identity.** A Mainnet account with enough balance to cover contract deployment and the canary's initial transactions. Confirm the address and balance out-of-band; do not paste secrets into tickets or chat.
- [ ] **Built WASM artifacts.** Build the contracts and confirm the expected `.wasm` files exist in the build output directory. Record the artifact hashes.
- [ ] **Mainnet configuration.** Copy `config.mainnet.example.json` to your local Mainnet config file and fill in the required fields (network, RPC endpoint, contract IDs, deployer identity reference). Do **not** commit the filled-in file if it contains environment-specific or sensitive values.
- [ ] **Artifact verification.** Run the artifact verification script and confirm it passes before deploying:

  ```bash
  ./scripts/verify-artifacts.sh
  ```

  Record the command output (redact any environment-specific paths if needed).
- [ ] **Reviewer assigned.** A second contributor familiar with the affected contracts has agreed to review the manifest and sign off on the canary.

## Limited-Scope Activation

The goal of activation is to publish the smallest possible surface to Mainnet so it can be observed safely.

1. **Confirm the canary scope.** Decide up front whether the canary is:
   - a **single contract** deployment, or
   - a deployment with a **limited supply / mint cap** configured in the contract's init parameters.

   Write the chosen scope and its numeric limits (if any) in the deployment ticket before running anything.

2. **Deploy with `deploy.ts`.** Use the deployment script with the Mainnet config and the canary scope you selected. Pass only the parameters required for the limited scope; do not enable features reserved for the full rollout.

   ```bash
   # Example invocation — adjust flags to match deployment/scripts/README.md
   npx ts-node deployment/scripts/deploy.ts --config <path-to-mainnet-config.json>
   ```

   Capture the deployment output, including the deployed contract ID(s) and transaction hash(es).

3. **Review the generated manifest.** The deploy script writes a manifest describing what was published. Open it and confirm:
   - the contract ID(s) match the deployment output,
   - the network is Mainnet,
   - the scope fields (supply / cap / enabled features) match the canary scope you declared in step 1,
   - no unexpected contracts or features were included.

   Do not continue until a reviewer has confirmed the manifest matches the declared scope.

4. **Verify the manifest.** Run the manifest verification script against the generated manifest:

   ```bash
   npx ts-node deployment/scripts/verify-manifest.ts --manifest <path-to-manifest.json>
   ```

   Confirm it reports success and that the manifest fields it checks (contract IDs, network, scope) are consistent with the deployment output.

## Observation Window and Metrics

After activation, observe the canary for an agreed window (for example, 24–72 hours, or until the reviewer's signoff criteria are met). During the window, run the health checks below at a regular cadence and record the results.

- **Manifest health.** Re-run `verify-manifest.ts` against the live manifest to confirm the deployed state still matches what was published:

  ```bash
  npx ts-node deployment/scripts/verify-manifest.ts --manifest <path-to-manifest.json>
  ```

- **Deployment health.** Run the deployment verification script to confirm the on-chain state is reachable and consistent:

  ```bash
  ./deployment/scripts/verify-deployment.sh
  ```

- **Operational signals to watch.** Record, at minimum:
  - transaction success/failure counts for the canary contract,
  - any error responses from the RPC endpoint,
  - balance changes on the deployer identity,
  - any unexpected events emitted by the canary contract.

Record each observation with a timestamp and the exact command used. If a check fails, stop the observation window and move to [Rollback](#rollback).

## Signoff Checklist

A reviewer signs off only when every item below is checked and the evidence is attached to the deployment ticket.

- [ ] Canary scope matches the declared scope (single contract or limited supply/cap).
- [ ] `verify-artifacts.sh` passed before deployment.
- [ ] `verify-manifest.ts` passed immediately after deployment and again at the end of the observation window.
- [ ] `verify-deployment.sh` passed at the end of the observation window.
- [ ] Observation window completed with no unresolved failures.
- [ ] Operational signals recorded for the full window.
- [ ] No secrets, private keys, or personal data appear in the ticket or attached evidence.
- [ ] Reviewer confirms the manifest and deployment output are consistent.

## Expansion Criteria

Expand beyond the canary only when **all** of the following are true:

- The signoff checklist is complete and signed by the assigned reviewer.
- The observation window completed without unresolved failures.
- The canary's on-chain behavior matches the expected behavior documented for the contract.
- A follow-up deployment plan for the expanded scope has been reviewed, including its own manifest review and verification steps.

If any criterion is not met, do not expand. Either extend the observation window or roll back.

## Rollback

Rollback is the default action when a health check fails or the reviewer cannot sign off.

1. **Stop further canary activity.** Do not send additional transactions to the canary contract.
2. **Record the failure.** Capture the failing command, its output, and the timestamp in the deployment ticket.
3. **Disable or pause the canary contract** using the contract's own pause/disable mechanism if one exists. Follow the contract's documented procedure; do not improvise state changes.
4. **Revert configuration.** Restore the previous Mainnet config and manifest references so downstream tooling no longer points at the canary.
5. **Verify the rollback.** Re-run `verify-deployment.sh` and confirm the canary is no longer active in the expected way.
6. **Notify the reviewer** and record the rollback in the deployment ticket, including the reason and the commands used.

## Validation Record

The following was run while authoring this document, in a local checkout without Mainnet access:

| Check | Command | Result | Notes |
| --- | --- | --- | --- |
| Artifact verification script exists and is executable | `test -x scripts/verify-artifacts.sh` | _record result_ | Local only; does not exercise Mainnet. |
| Manifest verification script exists | `test -f deployment/scripts/verify-manifest.ts` | _record result_ | Local only. |
| Deployment verification script exists and is executable | `test -x deployment/scripts/verify-deployment.sh` | _record result_ | Local only. |
| Mainnet example config exists | `test -f config.mainnet.example.json` | _record result_ | Local only. |

**Environment limits:** No Mainnet RPC endpoint, funded identity, or built WASM artifacts were available during authoring. The activation, observation, signoff, expansion, and rollback steps above are therefore **unverified against Mainnet** and must be exercised by a maintainer with Mainnet access before this playbook is treated as validated. Update this table with the actual commands and results once that exercise is complete.

## Related Documents

- `README.md` — repository overview and entry points.
- `deployment/scripts/README.md` — contracts for the deployment and verification scripts referenced above.
- `config.mainnet.example.json` — example Mainnet configuration; copy and fill in locally, never commit secrets.