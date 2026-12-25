# Contract Negative Test Matrix

This document catalogs **missing negative test scenarios** across all Rust contracts in the Veritoken repository. It is intended as a review and planning artifact for contributors adding negative-path coverage. It does **not** add or modify tests; it records what exists, what is missing, and where new tests should live.

## Scope

Contracts reviewed:

- `contracts/rwa-token` (including `src/roles.rs`, `src/compliance.rs`, `src/admin.rs`)
- `contracts/compliance-engine`
- `contracts/kyc-registry`
- `contracts/carbon-credit-token`
- `contracts/invoice-token`
- `contracts/property-token`

Existing test files inspected:

- `contracts/rwa-token/src/test.rs`
- `contracts/compliance-engine/src/test.rs`
- `contracts/kyc-registry/src/test.rs`
- `contracts/carbon-credit-token/src/test.rs`
- `contracts/invoice-token/src/test.rs`
- `contracts/property-token/src/test.rs`

Error names are cross-referenced against `docs/contract-error-catalog.md`. Where a scenario references an error variant, the name must match the catalog; if the catalog and code disagree, treat the catalog as the source of truth and file a follow-up to reconcile.

## Coverage Status Legend

| Status | Meaning |
| --- | --- |
| **Covered** | A negative test exists in the listed test file and asserts the expected error/behavior. |
| **Partial** | A test exercises the path but does not assert the specific error, or only covers one of several boundary values. |
| **Missing** | No negative test exists for this scenario. |
| **N/A** | The scenario does not apply to this contract (reason noted). |

## Scenario Categories

Each contract is evaluated against five categories:

1. **Invalid roles** — caller lacks the required role or authorization.
2. **Duplicate actions** — re-initialization, double-mint, double-burn, duplicate registration, repeated pause/unpause.
3. **Boundary amounts** — zero, one, max supply, overflow, underflow, amount exceeding balance or allowance.
4. **Expiry** — expired credentials, expired invoices, expired compliance records, timestamp boundaries.
5. **Paused state** — state-changing calls while the contract or token is paused.

## Matrix

### `contracts/rwa-token`

| Scenario | Contract | Expected error / behavior | Current coverage | Suggested test location |
| --- | --- | --- | --- | --- |
| Non-admin calls `initialize` | rwa-token | `Unauthorized` (per error catalog) | Missing | `contracts/rwa-token/src/test.rs` |
| Non-admin calls admin-only setters (`admin.rs`) | rwa-token | `Unauthorized` | Partial — verify each setter | `contracts/rwa-token/src/test.rs` |
| Caller without minter role calls `mint` | rwa-token | `Unauthorized` / role error from `roles.rs` | Missing | `contracts/rwa-token/src/test.rs` |
| Caller without burner role calls `burn` | rwa-token | `Unauthorized` / role error | Missing | `contracts/rwa-token/src/test.rs` |
| Caller without compliance role updates compliance config (`compliance.rs`) | rwa-token | `Unauthorized` | Missing | `contracts/rwa-token/src/test.rs` |
| Re-initialize already-initialized contract | rwa-token | `AlreadyInitialized` | Missing | `contracts/rwa-token/src/test.rs` |
| Duplicate role grant to same address | rwa-token | Idempotent or `RoleAlreadyGranted` (confirm in `roles.rs`) | Missing | `contracts/rwa-token/src/test.rs` |
| Revoke role not held by address | rwa-token | `RoleNotFound` or no-op (confirm in `roles.rs`) | Missing | `contracts/rwa-token/src/test.rs` |
| Mint amount `0` | rwa-token | `InvalidAmount` (confirm catalog) | Missing | `contracts/rwa-token/src/test.rs` |
| Mint exceeding max supply | rwa-token | `MaxSupplyExceeded` | Missing | `contracts/rwa-token/src/test.rs` |
| Burn amount greater than balance | rwa-token | `InsufficientBalance` | Missing | `contracts/rwa-token/src/test.rs` |
| Transfer amount greater than balance | rwa-token | `InsufficientBalance` | Partial — verify boundary | `contracts/rwa-token/src/test.rs` |
| Transfer to self | rwa-token | Confirm expected behavior in code | Missing | `contracts/rwa-token/src/test.rs` |
| Transfer from non-compliant address | rwa-token | `NotCompliant` (per `compliance.rs`) | Missing | `contracts/rwa-token/src/test.rs` |
| Transfer to non-compliant address | rwa-token | `NotCompliant` | Missing | `contracts/rwa-token/src/test.rs` |
| Transfer with expired compliance record | rwa-token | `ComplianceExpired` (confirm catalog) | Missing | `contracts/rwa-token/src/test.rs` |
| Mint/transfer/burn while paused | rwa-token | `Paused` | Missing | `contracts/rwa-token/src/test.rs` |
| Pause when already paused | rwa-token | `AlreadyPaused` or idempotent (confirm in `admin.rs`) | Missing | `contracts/rwa-token/src/test.rs` |
| Unpause when not paused | rwa-token | `NotPaused` or idempotent (confirm in `admin.rs`) | Missing | `contracts/rwa-token/src/test.rs` |

### `contracts/compliance-engine`

| Scenario | Contract | Expected error / behavior | Current coverage | Suggested test location |
| --- | --- | --- | --- | --- |
| Non-admin updates rules | compliance-engine | `Unauthorized` | Missing | `contracts/compliance-engine/src/test.rs` |
| Non-admin adds/removes rule | compliance-engine | `Unauthorized` | Missing | `contracts/compliance-engine/src/test.rs` |
| Re-initialize | compliance-engine | `AlreadyInitialized` | Missing | `contracts/compliance-engine/src/test.rs` |
| Duplicate rule registration | compliance-engine | `RuleAlreadyExists` (confirm catalog) | Missing | `contracts/compliance-engine/src/test.rs` |
| Remove non-existent rule | compliance-engine | `RuleNotFound` | Missing | `contracts/compliance-engine/src/test.rs` |
| Check compliance for unknown address | compliance-engine | Confirm expected behavior (default deny vs error) | Missing | `contracts/compliance-engine/src/test.rs` |
| Rule with zero threshold / boundary amount | compliance-engine | `InvalidAmount` or `InvalidRule` (confirm catalog) | Missing | `contracts/compliance-engine/src/test.rs` |
| Rule evaluation with expired record | compliance-engine | `ComplianceExpired` | Missing | `contracts/compliance-engine/src/test.rs` |
| Rule evaluation at exact expiry timestamp | compliance-engine | Confirm inclusive/exclusive boundary in code | Missing | `contracts/compliance-engine/src/test.rs` |
| Rule update while paused | compliance-engine | `Paused` | Missing | `contracts/compliance-engine/src/test.rs` |

### `contracts/kyc-registry`

| Scenario | Contract | Expected error / behavior | Current coverage | Suggested test location |
| --- | --- | --- | --- | --- |
| Non-admin registers KYC record | kyc-registry | `Unauthorized` | Missing | `contracts/kyc-registry/src/test.rs` |
| Non-admin revokes KYC record | kyc-registry | `Unauthorized` | Missing | `contracts/kyc-registry/src/test.rs` |
| Re-initialize | kyc-registry | `AlreadyInitialized` | Missing | `contracts/kyc-registry/src/test.rs` |
| Duplicate registration for same address | kyc-registry | `AlreadyRegistered` (confirm catalog) | Missing | `contracts/kyc-registry/src/test.rs` |
| Revoke non-existent record | kyc-registry | `RecordNotFound` | Missing | `contracts/kyc-registry/src/test.rs` |
| Verify expired KYC record | kyc-registry | `KycExpired` (confirm catalog) | Missing | `contracts/kyc-registry/src/test.rs` |
| Verify at exact expiry timestamp | kyc-registry | Confirm inclusive/exclusive boundary | Missing | `contracts/kyc-registry/src/test.rs` |
| Register with expiry in the past | kyc-registry | `InvalidExpiry` (confirm catalog) | Missing | `contracts/kyc-registry/src/test.rs` |
| Register/revoke while paused | kyc-registry | `Paused` | Missing | `contracts/kyc-registry/src/test.rs` |

### `contracts/carbon-credit-token`

| Scenario | Contract | Expected error / behavior | Current coverage | Suggested test location |
| --- | --- | --- | --- | --- |
| Non-minter mints credits | carbon-credit-token | `Unauthorized` | Missing | `contracts/carbon-credit-token/src/test.rs` |
| Non-burner retires credits | carbon-credit-token | `Unauthorized` | Missing | `contracts/carbon-credit-token/src/test.rs` |
| Re-initialize | carbon-credit-token | `AlreadyInitialized` | Missing | `contracts/carbon-credit-token/src/test.rs` |
| Duplicate project registration | carbon-credit-token | `ProjectAlreadyExists` (confirm catalog) | Missing | `contracts/carbon-credit-token/src/test.rs` |
| Mint `0` credits | carbon-credit-token | `InvalidAmount` | Missing | `contracts/carbon-credit-token/src/test.rs` |
| Mint exceeding project cap / max supply | carbon-credit-token | `MaxSupplyExceeded` | Missing | `contracts/carbon-credit-token/src/test.rs` |
| Retire more than balance | carbon-credit-token | `InsufficientBalance` | Missing | `contracts/carbon-credit-token/src/test.rs` |
| Retire from expired project / vintage | carbon-credit-token | `Expired` (confirm catalog) | Missing | `contracts/carbon-credit-token/src/test.rs` |
| Mint/retire/transfer while paused | carbon-credit-token | `Paused` | Missing | `contracts/carbon-credit-token/src/test.rs` |

### `contracts/invoice-token`

| Scenario | Contract | Expected error / behavior | Current coverage | Suggested test location |
| --- | --- | --- | --- | --- |
| Non-issuer mints invoice tokens | invoice-token | `Unauthorized` | Missing | `contracts/invoice-token/src/test.rs` |
| Non-admin settles invoice | invoice-token | `Unauthorized` | Missing | `contracts/invoice-token/src/test.rs` |
| Re-initialize | invoice-token | `AlreadyInitialized` | Missing | `contracts/invoice-token/src/test.rs` |
| Duplicate invoice ID registration | invoice-token | `InvoiceAlreadyExists` (confirm catalog) | Missing | `contracts/invoice-token/src/test.rs` |
| Mint `0` invoice amount | invoice-token | `InvalidAmount` | Missing | `contracts/invoice-token/src/test.rs` |
| Mint exceeding invoice face value | invoice-token | `ExceedsInvoiceAmount` (confirm catalog) | Missing | `contracts/invoice-token/src/test.rs` |
| Settle already-settled invoice | invoice-token | `AlreadySettled` (confirm catalog) | Missing | `contracts/invoice-token/src/test.rs` |
| Settle expired invoice | invoice-token | `InvoiceExpired` (confirm catalog) | Missing | `contracts/invoice-token/src/test.rs` |
| Settle at exact due-date timestamp | invoice-token | Confirm inclusive/exclusive boundary | Missing | `contracts/invoice-token/src/test.rs` |
| Mint/settle/transfer while paused | invoice-token | `Paused` | Missing | `contracts/invoice-token/src/test.rs` |

### `contracts/property-token`

| Scenario | Contract | Expected error / behavior | Current coverage | Suggested test location |
| --- | --- | --- | --- | --- |
| Non-admin registers property | property-token | `Unauthorized` | Missing | `contracts/property-token/src/test.rs` |
| Non-minter mints property shares | property-token | `Unauthorized` | Missing | `contracts/property-token/src/test.rs` |
| Re-initialize | property-token | `AlreadyInitialized` | Missing | `contracts/property-token/src/test.rs` |
| Duplicate property registration | property-token | `PropertyAlreadyExists` (confirm catalog) | Missing | `contracts/property-token/src/test.rs` |
| Mint `0` shares | property-token | `InvalidAmount` | Missing | `contracts/property-token/src/test.rs` |
| Mint exceeding total shares | property-token | `MaxSupplyExceeded` | Missing | `contracts/property-token/src/test.rs` |
| Transfer exceeding balance | property-token | `InsufficientBalance` | Missing | `contracts/property-token/src/test.rs` |
| Transfer of expired/restricted property | property-token | `Expired` / `Restricted` (confirm catalog) | Missing | `contracts/property-token/src/test.rs` |
| Mint/transfer while paused | property-token | `Paused` | Missing | `contracts/property-token/src/test.rs` |

## Cross-Cutting Notes

- **Error name verification**: Every `Expected error` above marked "confirm catalog" must be checked against `docs/contract-error-catalog.md` before writing a test. If the catalog lacks the variant, add it to the catalog in the same PR as the test.
- **Timestamp boundaries**: Expiry tests should cover both `now < expiry` (valid) and `now >= expiry` (invalid) to pin down inclusive/exclusive semantics. Record the chosen semantics in the test name or a comment.
- **Paused-state coverage**: Each contract should have at least one test per state-changing entry point while paused. Prefer a table-driven test per contract to keep the suite small.
- **Duplicate actions**: "Idempotent vs error" is a design decision per contract. Confirm against the implementation before asserting; do not assume.
- **Role checks**: `contracts/rwa-token/src/roles.rs` is the reference for role semantics. Other contracts should mirror its error variants where applicable.

## Validation Commands

Run the narrowest relevant checks after adding tests:

```bash
# Per-contract test run (replace <contract> with the contract directory name)
cargo test -p <contract> --features testutils

# Full workspace test run
cargo test --workspace --features testutils

# Formatting and lint
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --features testutils -- -D warnings
```

### Environment Limits

- Tests requiring a live Soroban/RPC network are **not** exercised by `cargo test`; they are out of scope for this matrix.
- `--features testutils` must be enabled for contracts that gate test helpers behind that feature; omitting it may cause compile errors in test modules.
- WASM build checks (`cargo build --target wasm32-unknown-unknown --release`) are not required for negative-test additions but should be run in CI.
- No secrets, private keys, or real identities are needed to run these tests; all fixtures use synthetic addresses.

## Review Record

- **Owner**: Contract maintainers (see `CODEOWNERS` for `contracts/`).
- **Reviewer requirement**: A contributor familiar with the affected contract must confirm error names against `docs/contract-error-catalog.md` and confirm paused/expiry semantics against the implementation before tests are merged.
- **Status**: Matrix drafted from static inspection of the listed test files and source modules. No tests were executed as part of drafting this document; coverage statuses reflect the presence or absence of test functions, not runtime results.

## Related Documents

- `docs/contract-error-catalog.md` — canonical error variant names.
- `README.md` — repository overview and test commands.
- `contracts/rwa-token/src/roles.rs`, `compliance.rs`, `admin.rs` — role, compliance, and admin semantics referenced above.