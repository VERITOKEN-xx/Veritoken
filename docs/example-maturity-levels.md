# Example Project Maturity Levels

Every example in [`docs/examples/`](examples/README.md) and every entry in the
[Community Showcase](community-showcase.md) carries one of four statuses:
**Demo**, **Prototype**, **Production-reviewed**, or **Archived**. The status
tells a reader how much they can rely on the example. It does not describe
the Veritoken contracts themselves.

The rule for every status: **claim only what has evidence.** If an example
does not have the evidence a status requires, give it the lower status.

---

## The four statuses

| Status | Meaning | Safe to use for |
|---|---|---|
| **Demo** | Shows one workflow so a reader can learn the API. May skip error handling, retries, and edge cases. | Learning, local runs, testnet with synthetic accounts |
| **Prototype** | Runs a complete workflow with error handling, and has a recorded run against testnet or a local network. Not independently reviewed. | Starting point for your own integration, on testnet |
| **Production-reviewed** | A Prototype that a reviewer other than its author checked against a stated contract and SDK version, with the review recorded. | Starting point for a mainnet integration, **after your own review** |
| **Archived** | Kept for reference only. Not maintained, and may not work with the current contracts or SDK. | Reading history; never as a starting point |

**Production-reviewed is not an audit, a security guarantee, or legal or
compliance approval.** It means one named reviewer checked the example at one
revision. Anyone deploying to mainnet remains responsible for their own
review, keys, and compliance obligations. See the
[security checklist](security-checklist.md) and
[mainnet deployment guide](mainnet-deployment.md).

---

## Criteria

An example meets a status only when it meets every item for that status and
every status below it (except Archived).

### Demo

- [ ] Runs from the repository root with the command shown in its README entry.
- [ ] Uses only synthetic or placeholder values. No real addresses, secret
      keys, seed phrases, holder names, or KYC data.
- [ ] States which network it targets and which environment variables it needs.
- [ ] States whether it only reads (simulation) or also signs and submits.

### Prototype

- [ ] Handles errors: a failed RPC call, a wrong contract ID, or a contract
      error exits non-zero with a clear message, and is never reported as a
      valid result (for example, "status unknown" is not "not approved").
- [ ] Every function name, argument, and return shape matches the current
      contract source (`contracts/*/src/lib.rs`) or SDK (`sdk/src/`).
- [ ] Any write path is opt-in (for example `VERITOKEN_EXAMPLE_SUBMIT=1`) and
      off by default.
- [ ] A validation record lists the exact command, the network, the date, and
      the commit it was run at. Paths that were not run are marked
      **not exercised**.

### Production-reviewed

- [ ] A reviewer other than the author checked the example, and the record
      names them (GitHub handle), the date, and the commit.
- [ ] The record states the contract and SDK versions reviewed (see the
      [SDK version compatibility table](../sdk/README.md#version-compatibility)).
- [ ] Mainnet behavior is described: which calls cost fees, which need a
      funded account, and what happens if the RPC endpoint is unavailable.
- [ ] Secrets are read from the environment or a signer, never from the file,
      and the example never prints them.
- [ ] The review is repeated after any breaking change to a contract or SDK
      call the example uses. Until then, the example drops to **Prototype**.

### Archived

Move an example to Archived when any of these is true:

- it no longer matches the current contract or SDK API, and nobody will update it;
- a newer example covers the same workflow; or
- it depends on a network, package, or service that is no longer available.

When archiving, keep the file, add a line at its top saying it is archived and
which example replaces it (if any), and remove it from "getting started" links.

---

## Changing a status

| Change | Who | Evidence in the pull request |
|---|---|---|
| New example → Demo | Author | Demo checklist |
| Demo → Prototype | Author | Prototype checklist and validation record |
| Prototype → Production-reviewed | Author requests, reviewer approves | Reviewer, date, commit, versions, and the Production-reviewed checklist |
| Any → lower status | Anyone who finds a gap | The gap, for example a renamed contract function |
| Any → Archived | Maintainer | Reason, and the replacement example if any |

A status can always be lowered without waiting for a review. Raising it needs
the evidence above.

---

## Current classification

Statuses of the examples in [`docs/examples/`](examples/README.md) at the
revision in the validation record below. No example in this repository has a
recorded independent review or a recorded validation run with a commit, so
none is above **Demo** yet. Maintainers can raise a status by adding the
evidence above.

| Example | Status | Notes |
|---|---|---|
| [`python_example.py`](examples/python_example.py) | Demo | Workflow 3 signs and submits with `STELLAR_SECRET_KEY` |
| [`javascript_example.js`](examples/javascript_example.js) | Demo | Same workflows as the Python example |
| [`carbon_receipt.py`](examples/carbon_receipt.py) | Demo | Read-only |
| [`kyc_read_example.mjs`](examples/kyc_read_example.mjs) | Demo | Read-only; separates "not approved" from "status unknown" |
| [`mainnet_readonly_example.ts`](examples/mainnet_readonly_example.ts) | Demo | Read-only on mainnet; no signing |
| [`sdk_client_factory_example.ts`](examples/sdk_client_factory_example.ts) | Demo | |
| [`sdk_health_check_example.ts`](examples/sdk_health_check_example.ts) | Demo | |
| [`sdk_address_validation_example.ts`](examples/sdk_address_validation_example.ts) | Demo | Offline; exits `1` if any case fails |
| [`sdk_error_handling_example.ts`](examples/sdk_error_handling_example.ts) | Demo | |
| [`sdk_typed_events_example.ts`](examples/sdk_typed_events_example.ts) | Demo | |
| [`sdk_compliance_walkthrough.md`](examples/sdk_compliance_walkthrough.md) | Demo — needs review | Uses EVM-style placeholders (`RPC_URL` on port `8545`, `0x` private key) that do not apply to Stellar |
| [`sdk_property_dividend_walkthrough.md`](examples/sdk_property_dividend_walkthrough.md) | Demo — needs review | Uses EVM-style placeholders (`RPC_URL` on port `8545`, `0x` addresses) that do not apply to Stellar |

---

## Validation record

| Item | Value |
|---|---|
| Source revision reviewed | `main` at `1df0a6f` |
| Method | Listed every file in `docs/examples/`, read each file's header and its entry in [`docs/examples/README.md`](examples/README.md), and checked for real-looking secrets, write paths, and network targets. No example was run. |
| Findings | `docs/examples/README.md` links `sdk_compliance_walkthrough.ts` and `sdk_property_dividend_walkthrough.ts`, but only `.md` files with those names exist. It also links `kyc_sdk_walkthrough.md`, `invoice_sdk_walkthrough.md`, and `carbon_credit_sdk_walkthrough.md` in `docs/examples/`; the walkthroughs live at [`docs/sdk-kyc-walkthrough.md`](sdk-kyc-walkthrough.md), [`docs/sdk-invoice-walkthrough.md`](sdk-invoice-walkthrough.md), and [`docs/sdk-carbon-credit-walkthrough.md`](sdk-carbon-credit-walkthrough.md). The same README contains leftover `=======` merge markers. These are recorded here for a follow-up fix and were not changed. |
| Network behavior | Not exercised. |

**Assumptions.** Statuses apply to the example code and its documentation,
not to any deployment that uses them. Community Showcase entries are
classified by their authors when they are submitted, and maintainers may
lower a status they cannot verify.
