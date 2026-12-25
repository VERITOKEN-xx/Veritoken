# Soroban integration fixtures

The lifecycle suite runs against a local Stellar quickstart node, but contract
deployment is managed by reusable fixture plans rather than being repeated in
each test file.

## Run

From this directory:

```bash
npm install
npm run typecheck
npm run test:unit
```

`test:unit` uses in-memory RPC stubs, so it does not need a local node,
Docker, or built WASMs.

For the live lifecycle suite, first build the contracts and start quickstart:

```bash
# From the repository root
cargo build --release --target wasm32v1-none
docker compose up -d

# From tests/integration
npm run test:lifecycle
```

`STELLAR_RPC_URL`, `STELLAR_POLL_INTERVAL_MS`, and
`STELLAR_TRANSACTION_TIMEOUT_MS` can override the local defaults.

## Test-data privacy

Fixture accounts, constructor metadata, and mock responses in this suite
must stay synthetic. The accounts are derived deterministically from labels
(`veritoken-fixture:<label>`), except for the documented standalone
quickstart admin seed. Follow [docs/test-data-privacy.md](../../docs/test-data-privacy.md)
for the full rules and the pre-commit self-check commands.

## Add a fixture

1. Add a dependency-ordered plan to `fixtures/fixture-plans.ts`.
2. Declare every earlier contract needed by a step in `dependsOn`.
3. Build constructor arguments from the `FixtureContext`; deployed contract IDs
   are available through `context.contract(name)`.
4. Put one-time initialization in `afterDeploy`.
5. Use `beforeEach` and `runner.setup(plan)` so every test receives fresh
   contract state, then call `runner.teardown` from `afterEach`.

WASM uploads are cached only within the process. Contract deployments always
use a new deterministic salt derived from the fixture run ID and step name.
Failed setup releases all in-memory fixture state, and the next setup run uses a
new ID, so a deployment or RPC error does not poison later tests.

## Integration fixture maintenance checklist

Use this checklist when changing fixture plans, the fixture runner, the RPC
stubs, or the transport layer. It keeps the offline suite trustworthy and the
live suite reproducible.

### Ownership

- `fixtures/fixture-plans.ts` is the single source of truth for fixture
  dependency order, constructor arguments, and `afterDeploy` initialization.
  Changes there are owned by the contributor who adds or edits the plan and
  require review from a maintainer familiar with the affected contract.
- `fixture-runner.ts` owns lifecycle semantics (setup, teardown, in-process
  WASM cache, deterministic salts, and failure cleanup). Changes require review
  from a maintainer familiar with the integration harness.
- `mock-soroban-rpc.ts` and `soroban-transport.ts` own the offline RPC surface
  and the transport abstraction. Keep their behavior aligned with the real
  quickstart RPC responses; changes require review from a maintainer familiar
  with the Soroban RPC contract.
- `vitest.config.ts` and `package.json` own test discovery and script names.
  Do not rename scripts or test globs without updating this README and any CI
  references.

### Refresh triggers

Refresh or re-verify the fixtures when any of the following happens:

- A contract's constructor signature, initialization entry point, or exported
  WASM name changes.
- A new contract is added to the deployment graph or an existing dependency
  edge changes.
- The Soroban RPC request/response shape used by the transport or mocks changes
  (for example, a new simulation or submission field).
- The pinned quickstart image or Stellar SDK version is bumped.
- A live lifecycle run fails in a way that suggests stale fixture assumptions
  rather than a product bug.

### Refresh procedure

1. Update `fixtures/fixture-plans.ts` so every step lists all earlier contracts
   it needs in `dependsOn`, and build constructor arguments from
   `FixtureContext` via `context.contract(name)`.
2. Keep one-time initialization in `afterDeploy`; do not move it into test
   bodies.
3. If the RPC surface changed, update `mock-soroban-rpc.ts` and
   `soroban-transport.ts` together so the offline suite still exercises the
   same code paths as the live suite.
4. Run the offline checks from `tests/integration`:

   ```bash
   npm install
   npm run typecheck
   npm run test:unit
   ```

5. Only if a local node is available, rebuild the contracts and run the live
   suite as described in [Run](#run). Record in the pull request whether the
   live suite was actually exercised.

### Review requirements

- Confirm every new or changed step declares its full `dependsOn` list and
  that the plan remains dependency-ordered.
- Confirm `beforeEach` calls `runner.setup(plan)` and `afterEach` calls
  `runner.teardown`, so each test gets fresh contract state.
- Confirm failure cleanup still releases in-memory fixture state and that a new
  run ID is used after a failed setup.
- Confirm no secrets, private keys, seed phrases, or real account identifiers
  appear in fixtures, mocks, or test evidence. Use synthetic values such as
  `test-account-1` or placeholder keys.
- Confirm any wording about network behavior, compliance, or financial flows is
  cautious and matches the actual code path.

### Network-independent execution requirements

- `npm run test:unit` must pass with no local node, no Docker, and no built
  WASMs. It relies on `mock-soroban-rpc.ts` and in-memory stubs only.
- `npm run typecheck` must pass without network access.
- Do not add a unit test that reaches a real RPC endpoint, downloads a WASM, or
  depends on `STELLAR_RPC_URL`. Live-only behavior belongs in
  `npm run test:lifecycle`.
- Environment overrides (`STELLAR_RPC_URL`, `STELLAR_POLL_INTERVAL_MS`,
  `STELLAR_TRANSACTION_TIMEOUT_MS`) affect only the live suite; the offline
  suite must not read them.

### Validation record

For fixture maintenance changes, record in the pull request:

- The exact commands run (at minimum `npm run typecheck` and
  `npm run test:unit` from `tests/integration`) and their results.
- Whether `npm run test:lifecycle` was run, and if not, why (for example, no
  local quickstart node or Docker available).
- Any environment limits, such as a pinned quickstart image or SDK version
  that could not be exercised locally.
=======
