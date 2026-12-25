<p align="center">
  <img src="./assets/logo.svg" alt="Veritoken" width="320"/>
</p>

<p align="center"><strong>RWA Tokenization Starter Kit for Stellar</strong></p>

Veritoken is a toolkit for bringing real-world assets on-chain. It gives any team a compliant, auditable foundation for tokenizing invoices, property shares, and carbon credits — with KYC verification and transfer compliance baked in at the protocol level, not bolted on after the fact.

The name fuses *veritas* (Latin: truth) with *token* — signalling verifiable, on-chain ownership of real things.

---

## The Problem

Tokenizing real-world assets on Stellar today means rebuilding the same compliance infrastructure from scratch on every project. Teams spend months writing KYC hooks, transfer restriction logic, and compliance metadata schemas before they can ship a single asset. The result is duplicated, inconsistently implemented code across the ecosystem — and slower time-to-market for every team that comes after.

## The Solution

Veritoken is a reusable, composable kit of Soroban contracts that any team can fork and deploy in days. The compliance layer is not an afterthought — it is the foundation everything else is built on. Every token transfer runs through an on-chain KYC registry and a configurable compliance engine before it executes.

---

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Asset Token Layer                     │
│  invoice-token   property-token   carbon-credit-token   │
└────────────────────────┬────────────────────────────────┘
                         │ cross-contract calls
         ┌───────────────┴───────────────┐
         ▼                               ▼
┌─────────────────┐           ┌─────────────────────┐
│  KYC Registry   │           │  Compliance Engine   │
│                 │           │                      │
│ · Verifier mgmt │           │ · Transfer rules     │
│ · KYC tiers     │           │ · Blocklist          │
│ · Jurisdictions │           │ · Holding periods    │
│ · Expiry dates  │           │ · Pause / unpause    │
└─────────────────┘           └─────────────────────┘
```

### Contracts

| Contract | Description |
|---|---|
| `rwa-token` | Base SEP-41 token extended with RWA compliance hooks. Reusable for any asset type. |
| `kyc-registry` | On-chain KYC registry. Verifiers approve/revoke holders with tier (Basic / Accredited / Institutional) and jurisdiction metadata. |
| `compliance-engine` | Configurable transfer rules: max transfer size, minimum holding period, blocklist, emergency pause. |
| `invoice-token` | Tokenizes accounts-receivable invoices. Tracks face value, discount rate, due date, and IPFS document anchor. Settle-and-redeem lifecycle included. |
| `property-token` | Fractional real estate ownership. Includes a pro-rata dividend distribution mechanism with O(1) gas cost per holder. |
| `carbon-credit-token` | Issues verified carbon credits (1 token = 1 tonne CO₂e). Permanent on-chain retirement receipts with beneficiary metadata. |

For every public method, data structure, and error code exposed by these contracts, see the [Contract API Reference](docs/contract-api-reference.md).

For the naming consistency review of contract methods, parameters, and return
descriptions across the API reference and source entry points, see the
[Public API naming audit](docs/public-api-naming-audit.md).

For admin confirmations, configuration import outcomes, marketplace risk hints,
and status maintenance wording, see the [Frontend operations and review guide](docs/frontend-operations.md).

### Operational playbooks and verification artifacts

- [Mainnet canary deployment playbook](docs/mainnet-canary-playbook.md) — limited-scope activation, observation, signoff, and expansion or rollback.
- [Post-deployment evidence package](docs/post-deployment-evidence-package.md) — manifest, artifact hashes, transaction IDs, health checks, screenshots, and reviewer signoff.
- [SDK test coverage map](docs/sdk-test-coverage-map.md) — client construction, reads, writes, events, errors, networks, and packaging behavior.
- [Browser end-to-end smoke checklist](docs/browser-e2e-smoke-checklist.md) — load, wallet mock, route navigation, form submission, confirmation, and status views.

### Compliance is enforced at the protocol level

Every transfer on every asset token makes two cross-contract calls before any balance changes:

1. `KycRegistry::is_approved(address)` — checks both sender and receiver have active, non-expired KYC
2. `ComplianceEngine::can_transfer(from, to, amount)` — enforces all configured rules

Neither call can be bypassed by the application layer.

---

## Quick Start

Deployments produce a canonical manifest and independently auditable
verification report. See
[docs/deployment-automation.md](docs/deployment-automation.md) for planning,
resume, mainnet configuration, and verification details.
For how RPC hosts are selected, ordered, health-checked, and what privacy
considerations apply to configured endpoints, see the
[RPC endpoint selection guidance](docs/deployment-automation.md#rpc-endpoint-selection).
Before operating a live deployment, read the
[Incident Response Runbook](docs/incident-response.md) so you know how to pause
transfers, rotate admin keys, or recover from a compromised verifier if an
incident occurs.

**Prerequisites:** Rust, `wasm32v1-none` target (`rustup target add wasm32v1-none`), Stellar CLI, Node.js ≥ 20 (required by the frontend and workspace packages — if `node --version` reports an older release, see [Node.js version is too old](docs/troubleshooting.md#nodejs-version-is-too-old) for how to check and switch versions), Python 3 (`scripts/setup-local.sh` checks for `python3` and stops if it is missing). The Docker path below needs only Docker with Compose v2.

```bash
# Clone
git clone https://github.com/abore9769/Veritoken
cd Veritoken

# One-command bootstrap: checks tools, installs deps, creates and funds identity
bash scripts/setup-local.sh

# Or bootstrap + deploy in one step:
bash scripts/setup-local.sh --deploy

# Start the frontend
cd frontend
npm run dev
```

If setup fails at any point — toolchain, Docker, identity, funding, network, or
wallet — follow the [local setup troubleshooting decision tree](docs/troubleshooting.md#local-setup-troubleshooting-decision-tree)
to find the failing step and its fix.

The default `bash scripts/setup-local.sh` prepares the environment but does not
deploy contracts. From the repository root, continue with:

```bash
STELLAR_NETWORK=testnet bash scripts/deploy.sh veritoken-dev
npm --workspace frontend run dev
```

With `bash scripts/setup-local.sh --deploy`, contracts are deployed and verified
and frontend contract IDs are written before setup completes. Your next command
from the repository root is `npm --workspace frontend run dev`. The Vite dev
server listens on http://localhost:5173 by default. If you choose a
custom `--identity` or `--network`, use those same values for a later deployment.
With `--docker`, the frontend starts automatically; setup does not deploy contracts,
even if `--deploy` is also supplied. Follow the deployment steps in the
[Docker environment guide](docs/docker-environment.md#building-and-deploying-contracts).

The steps above were checked line by line against `scripts/setup-local.sh`,
`package.json`, and `docker-compose.yml`. See the
[README setup instructions audit](docs/readme-setup-audit.md) for the evidence
and the open items. If a step fails, start from the
[troubleshooting decision tree](docs/troubleshooting.md#decision-tree).

For the full CLI reference (deploy, KYC, compliance, tests):
=======

```bash
bash scripts/veritoken-cli.sh help
```

Common CLI operations:

```bash
# KYC
bash scripts/veritoken-cli.sh kyc approve <addr> 1 0 US
bash scripts/veritoken-cli.sh kyc check <addr>

# Compliance
bash scripts/veritoken-cli.sh compliance pause
bash scripts/veritoken-cli.sh compliance blocklist add <addr>

# Tests
bash scripts/veritoken-cli.sh test
bash scripts/veritoken-cli.sh sdk-test
```

### Docker (recommended for consistent local environments)

The full stack — Stellar standalone node, contract toolchain, and frontend dev server — can be started with a single command. No local Rust or Node.js installation required.

```bash
cp .env.docker.example .env.docker   # fill in secrets if needed (leave blank for local dev)
docker compose --env-file .env.docker up --build
bash scripts/docker-health.sh        # confirm the stack is ready
```

See [docs/docker-environment.md](docs/docker-environment.md) for full instructions, including the [Docker profile selection guide](docs/docker-environment.md#profile-selection) (standalone, indexer, frontend, and combined stack profiles with resource needs) and the [Docker data-reset instructions](docs/docker-environment.md#resetting-data) (which volumes, containers, identities, and manifests are removed or retained).

### Build contracts only

```bash
cargo build --release --target wasm32v1-none
```

### Run tests

```bash
cargo test --features testutils
```

> **No funded identity required for unit tests.** The command above runs
> entirely in the Soroban test environment — no live network, no testnet
> account, and no XLM balance needed. Only the workflows that submit real
> transactions (deployment, KYC approval against a live registry, compliance
> rule changes on-chain) require a funded Stellar identity. To set one up for
> testnet use, run `bash scripts/setup-identity.sh veritoken-dev`. Before
> relying on that identity for a deployment, confirm its backup and secret
> access policy with the
> [deployment identity backup verification](docs/deployment-automation.md#deployment-identity-backup-verification)
> checks. For a fully local stack with no network dependency at all, see the
> [Docker environment guide](docs/docker-environment.md).

To run only the deployment smoke tests:

```bash
cargo test -p smoke-tests
```

The [smoke suite](tests/smoke/tests/smoke.rs) registers each contract in the
Soroban test environment and checks that it initialises and that its core
read/write entry points respond. It does **not** need deployed contracts, a
local node, or a funded identity. The testnet deploy workflow runs the same
command after a deployment, but the tests do not read the deployed contract
IDs. Use `scripts/verify-deployment.sh` to check a real deployment. The crate
has no `testutils` feature, so do not add `--features testutils` to this
command. The broad command above already includes these tests. Per-crate
commands are listed in
[CONTRIBUTING.md](CONTRIBUTING.md#full-command-reference). For a map of
public contract entry points and business scenarios to the existing unit and
integration tests, see the
[contract test coverage map](docs/contract-test-coverage-map.md).

---

## Frontend

A React + Vite dashboard ships with the kit, wired to Freighter wallet and the Stellar SDK. It covers all five core workflows:

- **Dashboard** — overview of deployed asset types
- **Invoice** — form to tokenize an invoice with all compliance metadata
- **Property** — fractionalize real estate, view dividend state
- **Carbon Credits** — issue credits and submit retirements with on-chain receipts
- **KYC** — verifier interface to approve/revoke holders by tier and jurisdiction
- **Admin** — configure compliance rules and emergency pause

Copy `frontend/.env.example` to `frontend/.env` and fill in your deployed contract IDs to connect the UI to any network.

See [docs/frontend-environment.md](docs/frontend-environment.md) for what each `VITE_*` variable does and which ones are required. `VITE_` values are public in the browser bundle, so never put secrets in them.

For the carbon-credit unit convention, supply lifecycle, retirement behavior, and receipt lookup API, see [docs/carbon-credit-token.md](docs/carbon-credit-token.md). One on-chain token unit represents one metric tonne of CO2e, with `decimals() == 0`.

See [frontend workflow review](docs/frontend-workflow-review.md) for invoice review, dividend status terminology, draft retention, and the manual validation checklist.

### Invoice lifecycle

The `invoice-token` contract tracks an invoice through a small set of on-chain states. Settlement is a payment record on the invoice, not a token transfer — moving tokens between holders does not change the invoice state.

| State | Entered via | What happens on-chain |
|---|---|---|
| `Created` | `create_invoice` (or the constructor, for the first invoice) | Invoice metadata (face value, discount rate, due date, IPFS document anchor) is stored. No tokens exist yet. |
| `Issued` | `issue` | Tokens are minted against the invoice. |
| `PartiallySettled` | `partial_settle` | A partial payment is recorded against the invoice. Tokens are not moved. |
| `FullySettled` | `settle`, or `partial_settle` for the full face value | The full face value is recorded as settled. Tokens are not moved. |
| `Redeemed` | `redeem` (or `burn` / `burn_from`) | When a settled invoice's token supply reaches zero, it is marked redeemed. |

To check each transition and rejection against the contract, with the exact test that proves it, use the [invoice lifecycle validation worksheet](docs/invoice-lifecycle-validation-worksheet.md). To verify that all `InvoiceMeta` fields meet the minimum standards before creating or updating an invoice, use the [invoice metadata quality checklist](docs/invoice-metadata-quality-checklist.md). For the off-chain records that must support a `settle` or `partial_settle` call, see [invoice settlement evidence expectations](docs/invoice-settlement-evidence-expectations.md).

Each action maps to a method in the [Invoice Token section of the contract API reference](docs/contract-api-reference.md), which documents the full lifecycle and method signatures. For the invoice token's role in the wider kit, see the [Contracts](#contracts) table above.

---
## Extending Veritoken

The kit is designed to be forked and customised:

- **New asset types** — extend `rwa-token` and implement asset-specific lifecycle logic
- **Custom compliance rules** — add new rule fields to `ComplianceRules` in `compliance-engine`
- **Multi-verifier KYC** — the verifier list in `kyc-registry` supports any number of approved verifiers
- **Off-chain anchoring** — every asset contract has an IPFS hash field for linking to legal documents

Before writing storage code in a fork, read [docs/storage-patterns.md](docs/storage-patterns.md). It maps every `DataKey` in every contract to its storage tier, explains the rationale, and documents where TTL bumps occur — giving you the context needed to make correct decisions for your own asset type. For the recurring maintenance and spot-check cadence that keeps those entries alive, see the [Storage TTL maintenance schedule](docs/storage-ttl-maintenance-schedule.md).

For a full reference of every public method, data structure, and error code across all six contracts, see [docs/contract-api-reference.md](docs/contract-api-reference.md).

---

## Roadmap

- [x] Core contract suite — KYC registry, compliance engine, three asset templates
- [x] React frontend with Freighter wallet integration
- [x] CI pipeline (GitHub Actions) — fmt, clippy, tests, wasm build, frontend lint/build
- [x] Soroban test suite with simulated KYC and compliance scenarios
- [ ] SEP-41 compliance verification against the full standard
- [ ] Stellar CLI task runner for common admin operations
- [ ] Audit by an independent Soroban security reviewer
- [x] Mainnet deployment guide with production checklist — see [docs/mainnet-deployment.md](docs/mainnet-deployment.md)
- [x] Storage patterns reference — see [docs/storage-patterns.md](docs/storage-patterns.md)
- [x] Troubleshooting guide for common contributor and operator problems — see [docs/troubleshooting.md](docs/troubleshooting.md)
- [x] Language-specific integration examples (Python, JavaScript) — see [docs/examples/](docs/examples/)
- [x] Community showcase and contribution examples — see [docs/community-showcase.md](docs/community-showcase.md)
- [x] Gas and performance report with profiling script — see [docs/gas-report.md](docs/gas-report.md)
- [x] Security review checklist and hardening playbook — see [docs/security-checklist.md](docs/security-checklist.md)
- [x] TypeScript SDK wrapping contract clients for frontend developers — see [sdk/README.md](sdk/README.md)
- [x] Multi-network SDK configuration (testnet/mainnet/futurenet/standalone, env-var driven) — see [sdk/README.md#network-configuration](sdk/README.md#network-configuration)
- [x] Contract client generator/scaffold for adding new SDK clients — see [sdk/README.md#adding-a-new-contract-client](sdk/README.md#adding-a-new-contract-client)
- [x] Session action history for support/audit review in the Admin Panel
- [x] Dockerized local environment — see [docs/docker-environment.md](docs/docker-environment.md)
- [x] Release automation and changelog generation — see [docs/release-process.md](docs/release-process.md)
- [x] Secret-safe deployment documentation — see [docs/secret-safe-deployment.md](docs/secret-safe-deployment.md)
- [x] Rollback and recovery guide — see [docs/rollback-and-recovery.md](docs/rollback-and-recovery.md)
- [x] Test-data privacy rules for every suite — see [docs/test-data-privacy.md](docs/test-data-privacy.md)

---

## Repository Layout

```
Veritoken/
├── contracts/
│   ├── rwa-token/              # Base SEP-41 RWA token
│   ├── kyc-registry/           # On-chain KYC registry
│   ├── compliance-engine/      # Configurable transfer rules
│   ├── invoice-token/          # Invoice tokenization
│   ├── property-token/         # Fractional real estate
│   └── carbon-credit-token/    # Carbon credit lifecycle
├── frontend/                   # React + Vite + Freighter
│   └── src/
│       ├── lib/                # Stellar SDK + wallet bindings
│       ├── pages/              # One page per asset type
│       └── types/              # Shared TypeScript types
├── sdk/                        # @veritoken/sdk — TypeScript client library
│   ├── src/clients/            # One typed client per contract
│   ├── scripts/                # Contract client generator
│   └── README.md                # Getting started + usage reference
├── docs/
│   ├── docker-environment.md   # Docker local stack guide
│   ├── mainnet-deployment.md   # Production deployment checklist
│   ├── release-process.md      # Release and changelog process
│   ├── release-rollback-announcement-template.md # Rollback announcement template
│   ├── rollback-and-recovery.md # Rollback procedures
│   ├── secret-safe-deployment.md # Secret handling guidance
│   ├── test-data-privacy.md     # Synthetic test-data rules for every suite
│   ├── storage-patterns.md     # Storage tier reference
│   ├── verifier-key-revocation.md # Safe verifier retirement and revocation
│   ├── key-rotation-rehearsal.md # Admin and verifier key-rotation rehearsal
│   ├── compromised-verifier-drill.md # Compromised-verifier response drill
│   ├── incident-update-template.md # Customer-facing incident updates
│   ├── transfer-denial-troubleshooting.md # Deny reason → operator action matrix
│   └── incident-response.md   # Operational incident runbook
├── scripts/
│   ├── deploy.sh               # Build + deploy all contracts
│   ├── setup-identity.sh       # Create and fund testnet identity
│   ├── release.sh              # Version bump + tag automation
│   ├── docker-health.sh        # Verify Docker stack is ready
│   └── admin/                  # Admin operation helpers
├── .env.docker.example         # Docker env template (copy to .env.docker)
├── docker-compose.yml          # Full local stack definition
├── Dockerfile                  # Multi-stage dev image
└── .github/workflows/
    ├── ci.yml                  # Build and type-check on every push
    └── release.yml             # GitHub release on version tag push
```

---

## Documentation

| Document | Description |
|---|---|
| [docs/deployment-automation.md](docs/deployment-automation.md) | Resumable deployment, canonical manifests, and code/metadata verification |
| [docs/setup-script-rerun-behavior.md](docs/setup-script-rerun-behavior.md) | Which setup actions are idempotent, which need manual cleanup, and validation evidence |
| [docs/mainnet-deployment.md](docs/mainnet-deployment.md) | Step-by-step mainnet deployment with production checklist |
| [docs/mainnet-canary-playbook.md](docs/mainnet-canary-playbook.md) | Canary deployment playbook: limited-scope activation, observation, signoff, and expansion or rollback |
| [docs/post-deployment-evidence-package.md](docs/post-deployment-evidence-package.md) | Post-deployment evidence package: manifest, artifact hashes, transaction IDs, health checks, screenshots, and reviewer signoff |
| [docs/sdk-test-coverage-map.md](docs/sdk-test-coverage-map.md) | SDK test coverage map: client construction, reads, writes, events, errors, networks, and packaging behavior |
| [docs/browser-e2e-smoke-checklist.md](docs/browser-e2e-smoke-checklist.md) | Browser end-to-end smoke checklist: load, wallet mock, route navigation, form submission, confirmation, and status views |
| [docs/contract-initialization-prerequisites.md](docs/contract-initialization-prerequisites.md) | Every constructor and `initialize` parameter, and the one-time setup before an asset contract is usable |
| [docs/role-separation.md](docs/role-separation.md) | How issuer, admin, compliance operator, KYC verifier, pauser, and upgrader map to on-chain authority, with separation recommendations |
| [docs/invoice-lifecycle-validation-worksheet.md](docs/invoice-lifecycle-validation-worksheet.md) | Invoice state transitions and rejections, each tied to a unit test |
| [docs/event-name-review.md](docs/event-name-review.md) | Inventory of every contract event, and where the SDK and indexer names drift from it |
| [docs/database-migration-rehearsal-guide.md](docs/database-migration-rehearsal-guide.md) | Rehearsal procedure for event indexer schema changes: backup, dry run, migration, verification, and rollback |
| [docs/storage-patterns.md](docs/storage-patterns.md) | Storage tier rationale and TTL bump map for every `DataKey` |
| [docs/storage-ttl-maintenance-schedule.md](docs/storage-ttl-maintenance-schedule.md) | Recurring maintenance and spot-check schedule for storage tiers and TTLs |
| [docs/public-api-naming-audit.md](docs/public-api-naming-audit.md) | Naming consistency review of contract methods, parameters, and return descriptions |
| [docs/operator-alert-prioritization.md](docs/operator-alert-prioritization.md) | Severity labels and recommended action order for active operator dashboard alerts |
| [docs/sdk-network-selection-matrix.md](docs/sdk-network-selection-matrix.md) | Testnet, mainnet, futurenet, and standalone settings with required environment variables |
| [docs/sdk-support-escalation-template.md](docs/sdk-support-escalation-template.md) | SDK support escalation template: network, SDK and Stellar SDK versions, contract ID, transaction hash, and redacted request details |
| [docs/incident-response.md](docs/incident-response.md) | Operational runbook: pause, key rotation, compromised verifier, upgrade |
| [docs/key-rotation-rehearsal.md](docs/key-rotation-rehearsal.md) | Rehearsal of admin and verifier key rotation: preparation, rotation, verification, communication, and rollback |
| [docs/compromised-verifier-drill.md](docs/compromised-verifier-drill.md) | Drill for a compromised KYC verifier: detection, revocation, holder impact, evidence preservation, and recovery verification |
| [docs/incident-update-template.md](docs/incident-update-template.md) | Customer-facing incident update templates with deadlines for detection, containment, recovery, resolution, and follow-up |
| [docs/kyc-approval-lifecycle.md](docs/kyc-approval-lifecycle.md) | Every KYC holder state, transition, and required role, cross-referenced to contract methods and tests |
| [docs/kyc-jurisdiction-tier-guidance.md](docs/kyc-jurisdiction-tier-guidance.md) | How to use Basic / Accredited / Institutional tiers and jurisdiction codes, and how to declare supported jurisdictions |
| [docs/kyc-expiry-reminder-checklist.md](docs/kyc-expiry-reminder-checklist.md) | Monitoring cadence and actions before, at, and after KYC approval expiry |
| [docs/kyc-verifier-roster-review.md](docs/kyc-verifier-roster-review.md) | Repeatable review worksheet for active, revoked, expired, and backup verifiers |
| [docs/verifier-key-revocation.md](docs/verifier-key-revocation.md) | Retiring or revoking a KYC verifier without unexpected holder disruption |
| [docs/transfer-denial-troubleshooting.md](docs/transfer-denial-troubleshooting.md) | Maps transfer denials (KYC, blocklist, holding period, pause) to confirming queries and operator actions |
| [docs/frontend-environment.md](docs/frontend-environment.md) | Reference for every frontend `VITE_*` variable: purpose, format, and which are required |
| [docs/property-dividends.md](docs/property-dividends.md) | Dividend lifecycle for property tokens: holder prerequisites, distribution types, accrual, and claims |
| [docs/invoice-metadata-quality-checklist.md](docs/invoice-metadata-quality-checklist.md) | Field-by-field checklist for `InvoiceMeta` before `create_invoice` or `update_meta`: face value units, discount rate, due date, currency, IPFS hash, fee fields, and webhook |
| [docs/invoice-settlement-evidence-expectations.md](docs/invoice-settlement-evidence-expectations.md) | Off-chain records required to support partial and full settlement entries: payment confirmation, reconciliation, redemption caps, batch settlement, and dust |
| [docs/property-dividend-distribution-rehearsal-guide.md](docs/property-dividend-distribution-rehearsal-guide.md) | End-to-end rehearsal guide for a test distribution: preflight, snapshot, deposit, entitlement verification, holder claims, and reconciliation |
| [docs/property-holder-export-reconciliation-checklist.md](docs/property-holder-export-reconciliation-checklist.md) | Repeatable process for comparing on-chain share balances and dividend entitlements with the off-chain dividend ledger |
| [docs/glossary.md](docs/glossary.md) | Definitions of Veritoken terms: tiers, jurisdictions, verifiers, lockups, retirement receipts, dividend index, plus a contract/SDK/frontend naming table and completeness review |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Common problems and fixes for contributors and operators, with a decision tree grouped by toolchain, build, Docker, deployment, network, wallet, and runtime symptoms |
| [docs/examples/](docs/examples/) | Language-specific integration examples (Python, JavaScript), including the secret-free [mainnet read-only setup example](docs/examples/README.md#mainnet-read-only-setup) |
| [docs/community-showcase.md](docs/community-showcase.md) | Community integrations, extensions, and reference implementations built on Veritoken |
| [docs/example-maturity-levels.md](docs/example-maturity-levels.md) | Demo, Prototype, Production-reviewed, and Archived statuses for examples and showcase entries |
| [docs/gas-report.md](docs/gas-report.md) | Baseline gas and performance measurements |
| [docs/security-checklist.md](docs/security-checklist.md) | Security review checklist and hardening playbook |
| [docs/test-data-privacy.md](docs/test-data-privacy.md) | Privacy rules for test suites, fixtures, examples, screenshots, and validation evidence: synthetic identities and addresses only, with self-check commands and a documented standalone-seed exception |
| [docs/carbon-credit-token.md](docs/carbon-credit-token.md) | Carbon-credit units, supply lifecycle, retirement semantics, and receipt lookup |
| [sdk/README.md](sdk/README.md) | TypeScript SDK guide: getting started, multi-network configuration, per-contract reference, error/event handling, adding a new contract client, and the [versioning policy](sdk/VERSIONING.md) |
| [docs/documentation-version-labels.md](docs/documentation-version-labels.md) | Contract, SDK, frontend, and network versions each guide applies to, with the current version baseline |
| [docs/documentation-link-maintenance.md](docs/documentation-link-maintenance.md) | Repeatable procedure for finding broken, missing-anchor, and stale repository-relative links |
| [docs/bug-reproduction-checklist.md](docs/bug-reproduction-checklist.md) | What a bug report needs: versions, network, contract IDs, wallet, browser, logs, and redaction |

---

## Security

To report a vulnerability, please follow the [Security Policy](SECURITY.md). Do not open a public issue for security findings.

For operational incidents — emergency pause, admin key rotation, compromised verifier, contract upgrade — follow the [Incident Response Runbook](docs/incident-response.md).

For deployment secret handling and safe environment variable practices, see [docs/secret-safe-deployment.md](docs/secret-safe-deployment.md).

For the privacy rules that govern test suites, fixtures, examples, screenshots, and validation evidence, see [docs/test-data-privacy.md](docs/test-data-privacy.md).

For rollback and recovery procedures after a bad deployment or misconfiguration, see [docs/rollback-and-recovery.md](docs/rollback-and-recovery.md).

---

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for a full history of changes and the versioning policy.

---

## Contributing

Pull requests are welcome. All incoming issues and pull requests must conform to the project's [contribution templates](.github/ISSUE_TEMPLATE/) and [triage workflow](.github/triage-workflow.md).

New to the repository? Start with the [repository orientation guide](docs/repository-orientation.md) — a one-page map of the major folders, the most useful references, and the safest first commands to run locally.

For detailed instructions, please see [CONTRIBUTING.md](CONTRIBUTING.md).

1. Fork the repository
2. Create a feature branch (`git checkout -b feat/your-feature`)
3. Commit your changes
4. Open a pull request against `main`

Please ensure `cargo check --target wasm32v1-none` and `cargo test --features testutils` pass before submitting.

---

## License

MIT — see [LICENSE](LICENSE) for details.

---

## About

Built for the Stellar ecosystem as public infrastructure. The goal is for any team building an RWA product on Stellar to be able to start from Veritoken rather than starting from zero.

> *"Making it infrastructure the whole Stellar ecosystem can build on."*