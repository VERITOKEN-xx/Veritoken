# Documentation Version Labels

This page records which contract, SDK, and frontend versions, and which
Stellar networks, each guide applies to. Check a guide's row before you follow
it against a deployment or package version that differs from the current
baseline.

> **Scope and assumptions**
> - Labels were reviewed by reading each guide against the source at the
>   versions in [Current baseline](#current-baseline). They describe what a
>   guide covers. They do not mean the guide's procedure was run on that
>   network.
> - Labels live in this one index instead of in each guide, so a release
>   updates one file rather than every guide.
> - If a guide disagrees with its label, treat the source code as correct and
>   open an issue labelled `documentation` and `docs: version-label` (see the
>   [triage workflow](../.github/triage-workflow.md)).

---

## Current baseline

| Component | Version | Source of truth |
|---|---|---|
| Contracts (all crates) | `0.1.0` | `version` in `contracts/*/Cargo.toml`; release tags `vX.Y.Z` ([release-process.md](release-process.md)) |
| Soroban SDK (Rust) | `22.0.0` | `soroban-sdk` in the root [`Cargo.toml`](../Cargo.toml) |
| `@veritoken/sdk` | `0.1.0` | `version` in [`sdk/package.json`](../sdk/package.json); policy in [sdk/VERSIONING.md](../sdk/VERSIONING.md) |
| `@stellar/stellar-sdk` (SDK peer) | `>=12.0.0` | `peerDependencies` in [`sdk/package.json`](../sdk/package.json) |
| Frontend | `0.1.0` | `version` in [`frontend/package.json`](../frontend/package.json) |
| `@stellar/stellar-sdk` (frontend) | `^12.3.0` | `dependencies` in [`frontend/package.json`](../frontend/package.json) |
| `@stellar/freighter-api` (frontend) | `^2.0.0` | `dependencies` in [`frontend/package.json`](../frontend/package.json) |
| Node.js | `>= 20` | [README.md → Quick Start](../README.md#quick-start) |
| Rust toolchain | `stable`, target `wasm32v1-none` | [`rust-toolchain.toml`](../rust-toolchain.toml) |

Contracts, the SDK, and the frontend are versioned separately.
`scripts/release.sh` bumps only `contracts/*/Cargo.toml`.

## How to read a label

| Column | Value | Meaning |
|---|---|---|
| Contracts / SDK / Frontend | `0.1.0` | The guide describes this version of the component. |
| | `—` | The guide does not depend on this component. |
| Networks | `testnet`, `mainnet`, `futurenet`, `standalone` | The guide's steps target these networks (identifiers from the [SDK network selection matrix](sdk-network-selection-matrix.md)). |
| | `Any` | The guide describes contract or UI behavior that is the same on every network. |
| | `n/a` | The guide does not involve a live network (build, size, or unit-test work only). |

## Guide labels

| Guide | Contracts | SDK | Frontend | Networks |
|---|---|---|---|---|
| [carbon-credit-issuance-review-template.md](carbon-credit-issuance-review-template.md) | `0.1.0` | — | — | testnet, mainnet |
| [carbon-credit-retirement-receipt-requirements.md](carbon-credit-retirement-receipt-requirements.md) | `0.1.0` | `0.1.0` | — | testnet, mainnet |
| [carbon-credit-token.md](carbon-credit-token.md) | `0.1.0` | — | — | Any |
| [carbon-supply-reconciliation.md](carbon-supply-reconciliation.md) | `0.1.0` | — | — | testnet, mainnet |
| [compliance-change-log-template.md](compliance-change-log-template.md) | `0.1.0` | — | `0.1.0` | testnet, mainnet, standalone |
| [compliance-rule-inventory-template.md](compliance-rule-inventory-template.md) | `0.1.0` | — | — | testnet, mainnet |
| [contract-api-reference.md](contract-api-reference.md) | `0.1.0` | — | — | Any |
| [contract-error-catalog.md](contract-error-catalog.md) | `0.1.0` | `0.1.0` | `0.1.0` | Any |
| [contract-initialization-prerequisites.md](contract-initialization-prerequisites.md) | `0.1.0` | — | `0.1.0` | testnet, mainnet |
| [contract-size-budget.md](contract-size-budget.md) | `0.1.0` | — | — | n/a |
| [contract-upgrade-decision-checklist.md](contract-upgrade-decision-checklist.md) | `0.1.0` | `0.1.0` | `0.1.0` | testnet, mainnet, standalone |
| [deployment-automation.md](deployment-automation.md) | `0.1.0` | `0.1.0` | `0.1.0` | testnet, mainnet, standalone |
| [docker-environment.md](docker-environment.md) | `0.1.0` | — | `0.1.0` | standalone |
| [emergency-pause-drill.md](emergency-pause-drill.md) | `0.1.0` | — | — | testnet, mainnet, standalone |
| [event-name-review.md](event-name-review.md) | `0.1.0` | `0.1.0` | — | Any |
| [form-ux-improvements.md](form-ux-improvements.md) | — | — | `0.1.0` | Any |
| [frontend-environment.md](frontend-environment.md) | — | — | `0.1.0` | testnet, mainnet, standalone |
| [frontend-operations.md](frontend-operations.md) | `0.1.0` | — | `0.1.0` | Any |
| [frontend-workflow-review.md](frontend-workflow-review.md) | `0.1.0` | `0.1.0` | `0.1.0` | Any |
| [gas-report.md](gas-report.md) | `0.1.0` | — | — | testnet |
| [incident-response.md](incident-response.md) | `0.1.0` | `0.1.0` | `0.1.0` | testnet, mainnet |
| [invoice-lifecycle-validation-worksheet.md](invoice-lifecycle-validation-worksheet.md) | `0.1.0` | — | — | Any |
| [invoice-metadata-quality-checklist.md](invoice-metadata-quality-checklist.md) | `0.1.0` | — | — | Any |
| [invoice-settlement-evidence-expectations.md](invoice-settlement-evidence-expectations.md) | `0.1.0` | — | — | Any |
| [kyc-approval-lifecycle.md](kyc-approval-lifecycle.md) | `0.1.0` | — | — | Any |
| [kyc-carbon-form-review.md](kyc-carbon-form-review.md) | — | `0.1.0` | `0.1.0` | Any |
| [kyc-expiry-reminder-checklist.md](kyc-expiry-reminder-checklist.md) | `0.1.0` | — | `0.1.0` | testnet, mainnet |
| [kyc-jurisdiction-tier-guidance.md](kyc-jurisdiction-tier-guidance.md) | `0.1.0` | — | — | Any |
| [kyc-verifier-roster-review.md](kyc-verifier-roster-review.md) | `0.1.0` | — | `0.1.0` | testnet, mainnet |
| [mainnet-deployment.md](mainnet-deployment.md) | `0.1.0` | — | — | mainnet |
| [metadata-export-integration.md](metadata-export-integration.md) | `0.1.0` | `0.1.0` | — | Any |
| [metadata-retention-policy.md](metadata-retention-policy.md) | `0.1.0` | `0.1.0` | `0.1.0` | Any |
| [network-mismatch-warning.md](network-mismatch-warning.md) | — | — | `0.1.0` | testnet, mainnet |
| [operator-alert-prioritization.md](operator-alert-prioritization.md) | — | — | `0.1.0` | Any |
| [pre-deployment-go-no-go-worksheet.md](pre-deployment-go-no-go-worksheet.md) | `0.1.0` | — | — | testnet, mainnet |
| [property-dividend-distribution-rehearsal-guide.md](property-dividend-distribution-rehearsal-guide.md) | `0.1.0` | — | — | testnet, mainnet |
| [property-dividends.md](property-dividends.md) | `0.1.0` | — | — | Any |
| [property-holder-export-reconciliation-checklist.md](property-holder-export-reconciliation-checklist.md) | `0.1.0` | — | — | testnet, mainnet |
| [property-share-metadata-standards.md](property-share-metadata-standards.md) | `0.1.0` | — | — | Any |
| [public-api-naming-audit.md](public-api-naming-audit.md) | `0.1.0` | — | — | Any |
| [role-separation.md](role-separation.md) | `0.1.0` | — | — | Any |
| [rollback-and-recovery.md](rollback-and-recovery.md) | `0.1.0` | — | `0.1.0` | testnet, mainnet, standalone |
| [sdk-carbon-credit-walkthrough.md](sdk-carbon-credit-walkthrough.md) | `0.1.0` | `0.1.0` | — | testnet, mainnet |
| [sdk-fixture-refresh-checklist.md](sdk-fixture-refresh-checklist.md) | — | `0.1.0` | — | testnet, mainnet |
| [sdk-invoice-walkthrough.md](sdk-invoice-walkthrough.md) | `0.1.0` | `0.1.0` | — | Any |
| [sdk-kyc-walkthrough.md](sdk-kyc-walkthrough.md) | `0.1.0` | `0.1.0` | — | Any |
| [sdk-network-selection-matrix.md](sdk-network-selection-matrix.md) | — | `0.1.0` | — | testnet, mainnet, futurenet, standalone |
| [sdk-support-escalation-template.md](sdk-support-escalation-template.md) | — | `0.1.0` | — | testnet, mainnet, futurenet, standalone |
| [secret-safe-deployment.md](secret-safe-deployment.md) | `0.1.0` | — | `0.1.0` | testnet, mainnet, standalone |
| [security-checklist.md](security-checklist.md) | `0.1.0` | — | `0.1.0` | testnet, mainnet |
| [storage-layout.md](storage-layout.md) | `0.1.0` | — | — | Any |
| [storage-patterns.md](storage-patterns.md) | `0.1.0` | — | — | Any |
| [storage-ttl-maintenance-schedule.md](storage-ttl-maintenance-schedule.md) | `0.1.0` | `0.1.0` | — | testnet, mainnet |
| [submit-retry-behavior.md](submit-retry-behavior.md) | — | `0.1.0` | `0.1.0` | testnet, mainnet |
| [tier-based-compliance.md](tier-based-compliance.md) | `0.1.0` | — | — | Any |
| [transfer-denial-troubleshooting.md](transfer-denial-troubleshooting.md) | `0.1.0` | `0.1.0` | — | Any |
| [troubleshooting.md](troubleshooting.md) | `0.1.0` | `0.1.0` | `0.1.0` | testnet, mainnet |
| [verifier-key-revocation.md](verifier-key-revocation.md) | `0.1.0` | — | `0.1.0` | testnet, mainnet |
| [wallet-disconnected-messaging.md](wallet-disconnected-messaging.md) | — | — | `0.1.0` | Any |
| [examples/](examples/) | `0.1.0` | `0.1.0` | — | testnet, mainnet |
| [sdk/README.md](../sdk/README.md) | — | `0.1.0` | — | testnet, mainnet, futurenet, standalone |

Repository process guides do not depend on a component version and carry no
label: [bug-reproduction-checklist.md](bug-reproduction-checklist.md),
[community-showcase.md](community-showcase.md),
[documentation-link-maintenance.md](documentation-link-maintenance.md),
[glossary.md](glossary.md), [release-process.md](release-process.md),
[repository-orientation.md](repository-orientation.md), and this page.

## Keeping labels current

1. **New guide:** add a row in the same pull request that adds the guide.
2. **Version bump:** when a release changes a version in
   [Current baseline](#current-baseline), update that table. Then, for every
   guide whose column holds the old version, either confirm it still matches
   and update the version, or leave the old version so readers know it has
   not been re-checked, and open a `docs: version-label` issue.
3. **Network change:** when a guide gains or drops steps for a network, update
   its Networks column.
4. **Review record:** note in the pull request which rows you changed and how
   you checked them (for example "read `contracts/kyc-registry/src/lib.rs`
   at `v0.2.0`"). Do not record a network as verified unless you ran the
   steps there.
