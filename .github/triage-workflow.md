# Issue Triage Workflow

This document defines the lightweight issue triage matrix and process for Veritoken.

## Triage Matrix

### Priority Levels
| Level | Description |
|---|---|
| **P0 / Critical Security** | Critical security vulnerabilities, major regressions in core compliance logic, or total system breakage. Requires immediate attention. |
| **P1 / Core Engine** | Issues affecting the core functionality of the KYC registry, compliance engine, or base RWA tokens. |
| **P2 / Enhancements** | Feature requests, UI/UX improvements, documentation updates, and minor bug fixes. |

## Label Classifications
Every incoming issue gets labels from the groups below. Apply **one** category
label, **one** impact label, and **at least one** ownership label. Add network
and documentation labels only when they apply.

> **Assumption:** these label names are the project convention. A maintainer
> must create any label that does not yet exist under the repository's
> **Issues → Labels** settings before using it. The issue templates already
> apply `bug` (bug report) and `enhancement` (feature request) automatically.

### Category labels (what kind of issue)
| Label | Use when |
|---|---|
| `bug` | Existing behavior is wrong. Applied by the [bug report template](ISSUE_TEMPLATE/bug_report.md). |
| `enhancement` | A new feature or a change to intended behavior. Applied by the [feature request template](ISSUE_TEMPLATE/feature_request.md). |
| `documentation` | Only documentation needs to change; no code behavior is wrong. |
| `question` | A usage or support question. Close it or convert it to `bug` / `enhancement` once answered. |
| `good first issue` | Optional modifier for small, well-scoped issues (see [CONTRIBUTING.md](../CONTRIBUTING.md#good-first-issues)). |

### Impact labels (how urgent)
These map one-to-one to the [triage matrix](#triage-matrix) above.

| Label | Matrix level |
|---|---|
| `P0` | P0 / Critical Security |
| `P1` | P1 / Core Engine |
| `P2` | P2 / Enhancements |

If an issue is unclear, apply `P2` until it is reproduced, then re-assess.

### Ownership labels (which area and reviewer)
| Label | Area | Reviewed by |
|---|---|---|
| `contracts` | Soroban smart contracts under `contracts/` | Smart Contract team |
| `frontend` | React frontend under `frontend/` | Frontend team |
| `sdk` | TypeScript SDK under `sdk/` | Integration team |
| `deployment` | Docker, CI/CD, `scripts/`, and `deployment/` | Integration team |
| `security` | Security vulnerabilities or audit findings | Security lead (dual authorization before merging) |

An issue that spans areas gets every ownership label that applies. See
[Escalation Pathways](#escalation-pathways) for assignment rules.

### Network labels (where it was observed)
Use the network identifiers from the
[SDK network selection matrix](../docs/sdk-network-selection-matrix.md). Leave
these off when the issue does not depend on a network (for example, a unit test
or a documentation typo).

| Label | Use when the issue was observed on |
|---|---|
| `network: testnet` | Stellar testnet |
| `network: mainnet` | Stellar public network (mainnet) |
| `network: futurenet` | Stellar futurenet |
| `network: standalone` | A local standalone node (for example the Docker stack) |

### Documentation labels (what is wrong with the docs)
Add one of these alongside `documentation` (or alongside another category when
a code change also needs a docs update).

| Label | Use when |
|---|---|
| `docs: missing` | A workflow, field, or command has no documentation. |
| `docs: incorrect` | A guide contradicts the code, scripts, or contract API. |
| `docs: broken-link` | A link or anchor does not resolve, or points to stale content. See the [documentation link-maintenance procedure](../docs/documentation-link-maintenance.md). |
| `docs: version-label` | A guide's "applies to" label is missing or out of date. See [documentation version labels](../docs/documentation-version-labels.md). |

### Triage steps
1. Confirm the issue does not contain secrets or sensitive data (see below). If it does, hide or edit the content first.
2. Apply one category label, one impact label, and the ownership labels.
3. For a `bug`, check the report against the [bug reproduction checklist](../docs/bug-reproduction-checklist.md). If required details are missing, ask for them before assigning the issue.
4. Add network and documentation labels when they apply.
5. Assign the issue following [Escalation Pathways](#escalation-pathways).

## Handling Sensitive Data in Reports
When filing a support or bug report, keep the following in mind:
- **Public chain identifiers are fine:** Public account addresses and transaction IDs/hashes may be shared when needed to diagnose an issue.
- **Never post secrets:** Do not include private keys, seed phrases, or other credentials in issues, comments, or logs.
- **Minimize personal data:** Avoid sharing unnecessary personal information, including KYC workflow context beyond what is required to reproduce the problem.
- **Sensitive vulnerabilities:** Do not report security vulnerabilities in public issues. Follow the private reporting process described in [SECURITY.md](../SECURITY.md).

## Escalation Pathways
- **Urgent Hotfixes:** P0 issues must be escalated by tagging the lead maintainers in the issue or via the project's communication channels. Hotfixes follow an accelerated review process.
- **Assignment Rules:**
  - `contracts` issues are reviewed by the Smart Contract team.
  - `frontend` issues are reviewed by the Frontend team.
  - `sdk` and `deployment` issues are reviewed by the Integration team.
  - `security` issues are reviewed by the Security lead and require dual-authorization before merging.
