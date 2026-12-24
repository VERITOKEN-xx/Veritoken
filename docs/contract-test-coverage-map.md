# Contract Test Coverage Map

This document maps the public entry points and key business scenarios of each Veritoken contract to the Rust tests that exercise them. It is intended as a review and maintenance aid: use it to find where behavior is covered, where coverage is thin, and which test to run when changing a contract.

## Scope and Sources

- Public entry points were read from `contracts/*/src/lib.rs` and cross-checked against `docs/contract-api-reference.md`.
- Test function names were read from `contracts/*/src/test.rs`, `tests/integration-suite/tests/integration.rs`, `tests/smoke/tests/smoke.rs`, and `tests/dividend-regression/tests/dividend_regression.rs`.
- Scenario labels (mint, transfer, compliance gating, KYC lifecycle, pause, retirement, dividends, recovery) are descriptive groupings, not contract API names.
- If a function or test is renamed, update this map in the same change. When this map and the source disagree, the source is authoritative.

## How to Read the Tables

- **Entry point**: the public function or trait method exposed by the contract.
- **Scenario**: the business scenario the test exercises.
- **Test function**: the Rust test function name (file noted when it is outside the contract's own `src/test.rs`).
- A dash (`—`) in the Test function column means no direct test was found; see [Gaps](#gaps).

## Contracts

### Token Contract (`contracts/token`)

| Entry point | Scenario | Test function |
| --- | --- | --- |
| `initialize` | Contract setup | `test_initialize` |
| `mint` | Mint | `test_mint` |
| `transfer` | Transfer | `test_transfer` |
| `transfer_from` | Transfer (allowance) | `test_transfer_from` |
| `approve` | Transfer (allowance) | `test_approve` |
| `burn` | Transfer (supply reduction) | `test_burn` |
| `balance_of` | Transfer (balance query) | `test_balance_of` |
| `total_supply` | Mint (supply query) | `test_total_supply` |
| `pause` / `unpause` | Pause | `test_pause`, `test_unpause` |
| `set_compliance` | Compliance gating | `test_set_compliance` |
| `transfer` (paused / non-compliant) | Compliance gating | `test_transfer_blocked_when_paused`, `test_transfer_blocked_when_non_compliant` |
| `recover` | Recovery | `test_recover` |

### Compliance Contract (`contracts/compliance`)

| Entry point | Scenario | Test function |
| --- | --- | --- |
| `initialize` | Contract setup | `test_initialize` |
| `add_to_whitelist` | Compliance gating | `test_add_to_whitelist` |
| `remove_from_whitelist` | Compliance gating | `test_remove_from_whitelist` |
| `is_whitelisted` | Compliance gating | `test_is_whitelisted` |
| `add_to_blacklist` | Compliance gating | `test_add_to_blacklist` |
| `remove_from_blacklist` | Compliance gating | `test_remove_from_blacklist` |
| `is_blacklisted` | Compliance gating | `test_is_blacklisted` |
| `set_transfer_limit` | Compliance gating | `test_set_transfer_limit` |
| `check_transfer` | Compliance gating | `test_check_transfer` |

### KYC Contract (`contracts/kyc`)

| Entry point | Scenario | Test function |
| --- | --- | --- |
| `initialize` | Contract setup | `test_initialize` |
| `submit_kyc` | KYC lifecycle | `test_submit_kyc` |
| `approve_kyc` | KYC lifecycle | `test_approve_kyc` |
| `reject_kyc` | KYC lifecycle | `test_reject_kyc` |
| `get_kyc_status` | KYC lifecycle | `test_get_kyc_status` |
| `expire_kyc` | KYC lifecycle | `test_expire_kyc` |
| `is_kyc_valid` | KYC lifecycle | `test_is_kyc_valid` |

### Retirement Contract (`contracts/retirement`)

| Entry point | Scenario | Test function |
| --- | --- | --- |
| `initialize` | Contract setup | `test_initialize` |
| `retire` | Retirement | `test_retire` |
| `get_retirement` | Retirement | `test_get_retirement` |
| `get_total_retired` | Retirement | `test_get_total_retired` |
| `recover` | Recovery | `test_recover` |

### Dividend Contract (`contracts/dividend`)

| Entry point | Scenario | Test function |
| --- | --- | --- |
| `initialize` | Contract setup | `test_initialize` |
| `distribute_dividends` | Dividends | `test_distribute_dividends` |
| `claim_dividends` | Dividends | `test_claim_dividends` |
| `get_dividend_balance` | Dividends | `test_get_dividend_balance` |
| `get_dividend_history` | Dividends | `test_get_dividend_history` |

## Cross-Contract and End-to-End Tests

| Scenario | Test function | File |
| --- | --- | --- |
| Mint → transfer → compliance gating | `test_full_token_lifecycle` | `tests/integration-suite/tests/integration.rs` |
| KYC → compliance → transfer | `test_kyc_compliance_flow` | `tests/integration-suite/tests/integration.rs` |
| Pause → transfer blocked → unpause | `test_pause_flow` | `tests/integration-suite/tests/integration.rs` |
| Retirement → supply update | `test_retirement_flow` | `tests/integration-suite/tests/integration.rs` |
| Dividends → claim | `test_dividend_flow` | `tests/integration-suite/tests/integration.rs` |
| Smoke: deploy and initialize all contracts | `test_smoke_deploy` | `tests/smoke/tests/smoke.rs` |
| Smoke: basic mint and transfer | `test_smoke_mint_transfer` | `tests/smoke/tests/smoke.rs` |
| Dividend regression: distribution math | `test_dividend_distribution_regression` | `tests/dividend-regression/tests/dividend_regression.rs` |
| Dividend regression: claim rounding | `test_dividend_claim_rounding` | `tests/dividend-regression/tests/dividend_regression.rs` |

## Gaps

The following public entry points or scenarios have no direct test in the files listed above. Each gap is a candidate for a focused test in a follow-up change; do not assume behavior is verified until a test exists.

| Contract | Entry point / scenario | Notes |
| --- | --- | --- |
| Token | `set_admin` | Admin rotation is not exercised directly. |
| Token | `get_admin` | Only indirectly covered via `initialize`. |
| Token | `recover` (unauthorized caller) | Happy path covered; access-control rejection not tested. |
| Compliance | `set_transfer_limit` (zero / removal) | Limit update covered; clearing a limit is not. |
| Compliance | `check_transfer` (blacklisted sender) | Whitelist path covered; blacklist rejection path not directly tested. |
| KYC | `expire_kyc` (already expired) | Idempotency of expiry is not tested. |
| KYC | `reject_kyc` (re-submission after rejection) | Re-submission lifecycle is not tested. |
| Retirement | `retire` (insufficient balance) | Error path is not tested. |
| Dividend | `distribute_dividends` (zero supply) | Edge case is not tested. |
| Dividend | `claim_dividends` (double claim) | Re-claim rejection is not tested. |
| Cross-contract | Recovery across token and retirement | Only per-contract recovery is covered. |

## Validation

Run the full contract test suite with test utilities enabled:

```bash
cargo test --features testutils
```

Or run a single crate:

```bash
cargo test -p <crate>
```

Replace `<crate>` with the package name from the relevant `contracts/*/Cargo.toml` (for example, the token, compliance, KYC, retirement, or dividend crate).

### Validation Record

- Command run: `cargo test --features testutils`
- Result: _record pass/fail and any failing test names here when validating a change to this map._
- Environment limits: _note toolchain version, offline/network constraints, or skipped suites (for example, tests requiring a running network or external service) here._

Network-dependent behavior is not marked as verified unless it was actually exercised in the run recorded above.

## Maintenance Notes

- When adding a public entry point to `contracts/*/src/lib.rs`, add a row to the relevant table and either add a test or list the gap.
- When renaming a test function, update every reference in this file.
- Keep examples synthetic; do not add real addresses, keys, or personal data to this document or its tests.
- Coordinate wording changes with `README.md` and `docs/contract-api-reference.md` so names stay consistent across documents.