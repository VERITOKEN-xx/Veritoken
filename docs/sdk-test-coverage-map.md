# SDK Test Coverage Map

This document maps the SDK behavior categories to the test files that exercise them. It is intended to help contributors and reviewers understand what is covered, where to add tests, and what remains untested.

## How to run the SDK tests

From the `sdk/` directory:

```bash
npm test
```

This runs `vitest run` (see `sdk/package.json`). For a single file:

```bash
npx vitest run src/errors.test.ts
```

**Environment limits**

- Tests run fully offline against in-memory mocks (`src/testing/mockRpc.ts`). No live RPC endpoint, network access, or credentials are required.
- Network-dependent behavior (real RPC latency, provider failover, rate limiting) is **not** exercised by the unit suite and is not marked as verified here.
- Coverage numbers are not enforced in CI; this map is a manual index, not a coverage gate.

## Coverage matrix

| Behavior category | Primary test files | Notes |
| --- | --- | --- |
| Client construction | `src/factory.test.ts`, `src/clients/base.test.ts` | Factory options, defaults, and per-client construction. |
| Reads | `src/clients/health.test.ts`, `src/clients/base.test.ts`, per-client suites (`src/clients/*.test.ts`) | Health and read paths are mocked via `mockRpc`. |
| Writes | `src/transaction.test.ts`, `src/pipeline.test.ts`, per-client suites (`src/clients/*.test.ts`) | Transaction building and pipeline submission. |
| Events | `src/eventParser.test.ts` | Event parsing and decoding from synthetic payloads. |
| Errors | `src/errors.test.ts` | Error classes, codes, and message shapes. |
| Networks | `src/network.test.ts` | Network identifiers and configuration. |
| Packaging / exports | `src/index.exports.test.ts` | Public surface exported from the package entry point. |
| Codec | `src/codec.test.ts` | Encoding/decoding helpers. |
| Metadata | `src/metadata.test.ts` | Metadata handling. |
| Alerts | `src/alerts.test.ts` | Alert helpers. |
| Auth | `src/auth.test.ts` | Auth helpers using synthetic values only. |
| Test utilities | `src/testing/mockRpc.test.ts` | Self-tests for the mock RPC harness. |

Per-client suites live alongside their clients under `src/clients/` (for example `src/clients/health.test.ts`). Each suite covers construction, reads, and writes for that client where applicable.

## Known coverage gaps

- **Live network behavior**: no integration tests against a real RPC endpoint; failover, retries, and rate-limit handling are unverified.
- **Packaging**: `src/index.exports.test.ts` checks the export surface but does not verify the built/published artifact (e.g. `dist/` output or `package.json` `exports` resolution).
- **End-to-end flows**: `pipeline.test.ts` and `transaction.test.ts` use mocks; full multi-step flows against a chain are not covered.
- **Error propagation across clients**: error mapping is tested in `errors.test.ts`, but per-client error translation is only partially covered in the per-client suites.
- **Auth edge cases**: `auth.test.ts` uses synthetic values; expiry/refresh against a live issuer is not covered.

## Adding tests

- Place client-specific tests next to the client (`src/clients/<name>.test.ts`).
- Use `src/testing/mockRpc.ts` for RPC interactions; do not add network calls to unit tests.
- Use synthetic or redacted values only — never real keys, tokens, or identities.
- Update this matrix when adding a new behavior category or test file.

## Related documents

- [`sdk/README.md`](../sdk/README.md) — SDK overview and usage.
- `sdk/package.json` — test scripts and dependencies.