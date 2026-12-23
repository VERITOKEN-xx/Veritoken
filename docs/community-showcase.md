# Community Showcase

This page collects integrations, extensions, and reference implementations built on top of Veritoken. It is maintained by the project maintainers and updated as the ecosystem grows.

If you have built something with Veritoken and would like to be listed here, see [How to contribute an example](#how-to-contribute-an-example) below.

Every entry carries a status — **Demo**, **Prototype**, **Production-reviewed**, or **Archived** — defined in [Example Project Maturity Levels](example-maturity-levels.md). A status describes the example, not the Veritoken contracts, and Production-reviewed is not an audit.

---

## Featured Integrations

*This section will grow as the community builds on Veritoken. Be the first to submit an integration — see the contribution guide below.*

| Project | Description | Author | Status | Link |
|---|---|---|---|---|
| *(your project here)* | *(a short description of what it does)* | *(GitHub handle)* | *(Demo / Prototype / Production-reviewed / Archived)* | *(repo or demo URL)* |

---

## Reference Implementations

The following examples ship directly in this repository and serve as starting points for new integrations:

| Example | Language | What it demonstrates | Status |
|---|---|---|---|
| [`docs/examples/python_example.py`](examples/python_example.py) | Python 3.10+ | Reading compliance rules, checking KYC state, submitting a transfer | Demo |
| [`docs/examples/javascript_example.js`](examples/javascript_example.js) | JavaScript (Node.js) | Same three workflows via raw Stellar SDK calls | Demo |
| [`docs/examples/sdk_client_factory_example.ts`](examples/sdk_client_factory_example.ts) | TypeScript | SDK client factory pattern (`createClients`) with mock injection for tests | Demo |

Statuses for every file in `docs/examples/` are listed in [Example Project Maturity Levels → Current classification](example-maturity-levels.md#current-classification).

See [`docs/examples/README.md`](examples/README.md) for setup instructions and how each example maps to the TypeScript SDK.

---

## Extension Points

Veritoken is designed to be forked and extended. Common extension patterns include:

### New asset types

Extend `rwa-token` by adding asset-specific lifecycle logic (e.g. settlement, maturity, coupon payments) while reusing the compliance layer as-is.

```rust
// contracts/my-asset-token/src/lib.rs
// Call compliance-engine::can_transfer before any balance mutation.
```

### Custom compliance rules

Add fields to `ComplianceRules` in `compliance-engine` to encode jurisdiction-specific requirements, accreditation thresholds, or time-based lock-ups.

### Alternative frontends

The TypeScript SDK (`sdk/`) is framework-agnostic. Any frontend that can import an npm package can use it to interact with deployed Veritoken contracts.

### Off-chain anchoring

Every asset contract has an IPFS hash field for linking to legal documents. Off-chain systems can index these events and serve document retrieval without modifying any contract code.

---

## How to contribute an example

To list an external project, open an issue with the
[Community Showcase Submission](../.github/ISSUE_TEMPLATE/community_showcase.md)
template first. It collects the project name, links, network, asset type,
compliance model, security caveats, and maintainer, which a maintainer reviews
before the project is added to the table.

### Intake review

Before adding a row to [Featured Integrations](#featured-integrations), a
maintainer checks the submission issue:

- [ ] Every field in the template is filled in, or marked as not applicable.
- [ ] The repository or demo link is public and loads.
- [ ] The network, asset type, and compliance model match what the project's
      own documentation says.
- [ ] Security caveats are stated, including audit status and whether
      Veritoken contracts were modified.
- [ ] The issue contains no secrets, private keys, or personal/KYC data.
- [ ] A maintainer GitHub handle is given for follow-up.

A listing is not an audit or endorsement. Maintainers may decline or remove
a listing, for example if the links stop working or a security issue is
reported.

### Adding an example to this repository

1. **Fork** the repository and add your example under `docs/examples/` (scripts, client code) or `contracts/` (new asset types).
2. **Add a row** to the Featured Integrations table above with a short description, a [maturity status](example-maturity-levels.md), and a link to your public repository or live demo. Choose the highest status whose checklist you meet, and include its evidence in the pull request; if unsure, use **Demo**.
3. **Open a pull request** against `main`. Maintainers will review and merge contributions that are working, documented, and relevant to the Stellar/Veritoken ecosystem.

Please follow the [contribution guide](../CONTRIBUTING.md) and ensure any contract code passes `cargo test --features testutils` before submitting.

---

## Stay Connected

- **Issues** — Feature requests, bug reports, and integration questions: [GitHub Issues](https://github.com/abore9769/Veritoken/issues)
- **Security** — Vulnerability disclosures: see [SECURITY.md](../SECURITY.md)
- **Changelog** — What changed and when: [CHANGELOG.md](../CHANGELOG.md)
