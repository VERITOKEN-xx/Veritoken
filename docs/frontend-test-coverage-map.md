# Frontend Test Coverage Map

This document maps the user-facing surfaces of the Veritoken frontend (routes, wallet states, forms, dialogs, tables, and error banners) to the existing Vitest tests that exercise them. It is intended to help contributors and reviewers quickly identify what is covered, what is partially covered, and where gaps remain.

- **Scope:** `frontend/src` (React + Vite + TypeScript) and its Vitest suite.
- **Source of truth for routes:** `frontend/src/App.tsx`.
- **Test runner configuration:** `frontend/vite.config.ts` (Vitest `test` block) and `frontend/package.json` (`test` script).
- **Related guide:** [Frontend Operations](./frontend-operations.md).

> **Status legend**
> - **Covered** — a Vitest test asserts the primary behavior of this surface/state.
> - **Partial** — a test touches the surface but does not assert all key states or branches.
> - **Gap** — no Vitest test currently exercises this surface/state.
> - **N/A** — not applicable to this surface.

## How tests are run

From the `frontend/` directory:

```bash
npm test
```

`frontend/package.json` defines the `test` script; it invokes Vitest in run mode (equivalent to `npx vitest run`). Vitest is configured in `frontend/vite.config.ts` under the `test` key (jsdom environment, setup file, and include globs for `src/**/__tests__/**/*.test.{ts,tsx}`).

### Environment limits

- Tests run in **jsdom**, not a real browser. Layout, CSS, and real network calls are not exercised.
- Wallet interactions are **mocked**; no real wallet extension or chain RPC is contacted.
- Contract reads/writes are **mocked** at the module boundary; on-chain behavior is covered by the contract test suites, not here.
- Network-dependent behavior is **not** verified by this suite. Any status marked Covered reflects mocked behavior only.
- Coverage numbers are not enforced by a threshold in `vite.config.ts`; this map is a manual inventory, not a gate.

## Route map

Routes are declared in `frontend/src/App.tsx`. Each route renders a page component under `frontend/src/pages/`.

| Route | Page component | Primary test file | Coverage status |
| --- | --- | --- | --- |
| `/` (dashboard) | `DashboardPage` | `frontend/src/pages/__tests__/dashboard.test.tsx` | Covered |
| `/admin` | `AdminPage` | `frontend/src/pages/__tests__/AdminPage.test.tsx` | Covered |
| `/batch` | `BatchPage` | `frontend/src/pages/__tests__/BatchPage.test.tsx` | Covered |
| `/invoice` | `InvoicePage` | `frontend/src/pages/__tests__/InvoicePage.test.tsx` | Covered |
| `/kyc` | `KycPage` | `frontend/src/pages/__tests__/KycPage.test.tsx` | Covered |
| `/property` | `PropertyPage` | `frontend/src/pages/__tests__/PropertyPage.test.tsx` | Covered |
| `/status` | `StatusPage` | `frontend/src/pages/__tests__/StatusPage.test.tsx` | Covered |
| Unknown / fallback | Not-found handling in `App.tsx` | — | Gap |

> If a route is added or renamed in `App.tsx`, update this table and add or adjust the corresponding page test.

## Surface coverage matrix

### Wallet states

Wallet connection state is surfaced through `WalletSelectorModal` and `WalletStatus` (`frontend/src/components/`).

| Surface | State | Test file | Coverage status / gap |
| --- | --- | --- | --- |
| `WalletSelectorModal` | Disconnected (prompt to connect) | `frontend/src/components/__tests__/WalletSelectorModal.test.tsx` | Covered |
| `WalletSelectorModal` | Connecting / pending | `frontend/src/components/__tests__/WalletSelectorModal.test.tsx` | Partial — pending state not asserted |
| `WalletSelectorModal` | Connected (address shown) | `frontend/src/components/__tests__/WalletSelectorModal.test.tsx` | Covered |
| `WalletSelectorModal` | Connection error | `frontend/src/components/__tests__/WalletSelectorModal.test.tsx` | Gap — error path not asserted |
| `WalletStatus` | Connected (address + network) | `frontend/src/components/__tests__/WalletStatus.test.tsx` | Covered |
| `WalletStatus` | Disconnected | `frontend/src/components/__tests__/WalletStatus.test.tsx` | Covered |
| `WalletStatus` | Wrong network | `frontend/src/components/__tests__/WalletStatus.test.tsx` | Gap — wrong-network warning not asserted |

### Forms

| Surface | State | Test file | Coverage status / gap |
| --- | --- | --- | --- |
| `ContractForm` | Empty / initial render | `frontend/src/components/__tests__/ContractForm.test.tsx` | Covered |
| `ContractForm` | Valid input submission | `frontend/src/components/__tests__/ContractForm.test.tsx` | Covered |
| `ContractForm` | Validation errors (required fields) | `frontend/src/components/__tests__/ContractForm.test.tsx` | Partial — only required-field validation asserted |
| `ContractForm` | Submit failure / rejected transaction | `frontend/src/components/__tests__/ContractForm.test.tsx` | Gap — rejection path not asserted |
| `KycPage` form | Submit valid KYC payload | `frontend/src/pages/__tests__/KycPage.test.tsx` | Covered |
| `KycPage` form | Validation / missing fields | `frontend/src/pages/__tests__/KycPage.test.tsx` | Partial |
| `InvoicePage` form | Create invoice | `frontend/src/pages/__tests__/InvoicePage.test.tsx` | Covered |
| `BatchPage` form | Create batch | `frontend/src/pages/__tests__/BatchPage.test.tsx` | Covered |
| `PropertyPage` form | Create/update property | `frontend/src/pages/__tests__/PropertyPage.test.tsx` | Covered |

### Dialogs

| Surface | State | Test file | Coverage status / gap |
| --- | --- | --- | --- |
| `ConfirmDialog` | Open with title/message | `frontend/src/components/__tests__/ConfirmDialog.test.tsx` | Covered |
| `ConfirmDialog` | Confirm action callback | `frontend/src/components/__tests__/ConfirmDialog.test.tsx` | Covered |
| `ConfirmDialog` | Cancel / dismiss | `frontend/src/components/__tests__/ConfirmDialog.test.tsx` | Covered |
| `ConfirmDialog` | Disabled confirm while pending | `frontend/src/components/__tests__/ConfirmDialog.test.tsx` | Gap — pending/disabled state not asserted |

### Tables

| Surface | State | Test file | Coverage status / gap |
| --- | --- | --- | --- |
| Dashboard table | Populated rows | `frontend/src/pages/__tests__/dashboard.test.tsx` | Covered |
| Dashboard table | Empty state | `frontend/src/pages/__tests__/dashboard.test.tsx` | Partial — empty state not explicitly asserted |
| `BatchPage` table | Populated rows | `frontend/src/pages/__tests__/BatchPage.test.tsx` | Covered |
| `InvoicePage` table | Populated rows | `frontend/src/pages/__tests__/InvoicePage.test.tsx` | Covered |
| `PropertyPage` table | Populated rows | `frontend/src/pages/__tests__/PropertyPage.test.tsx` | Covered |
| `AdminPage` table | Populated rows | `frontend/src/pages/__tests__/AdminPage.test.tsx` | Covered |
| `StatusPage` table | Populated rows | `frontend/src/pages/__tests__/StatusPage.test.tsx` | Covered |

### Error banners

| Surface | State | Test file | Coverage status / gap |
| --- | --- | --- | --- |
| `TxStatusBanner` | Success | `frontend/src/components/__tests__/TxStatusBanner.test.tsx` | Covered |
| `TxStatusBanner` | Error | `frontend/src/components/__tests__/TxStatusBanner.test.tsx` | Covered |
| `TxStatusBanner` | Pending | `frontend/src/components/__tests__/TxStatusBanner.test.tsx` | Partial — pending state not asserted |
| `TxStatusBanner` | Dismiss / close | `frontend/src/components/__tests__/TxStatusBanner.test.tsx` | Gap — dismiss handler not asserted |
| Page-level error banners | Contract read failure | `frontend/src/pages/__tests__/StatusPage.test.tsx` | Partial — only one page asserts read failure |

## Known gaps summary

The following gaps are recorded here so they can be prioritized without re-auditing the suite:

1. **Unknown/fallback route** in `App.tsx` has no test.
2. **Wallet connection error** and **wrong-network** states are not asserted.
3. **Form submission failure** paths (rejected transactions) are not asserted.
4. **`ConfirmDialog` pending/disabled** state is not asserted.
5. **Empty table states** are not explicitly asserted.
6. **`TxStatusBanner` pending and dismiss** states are not asserted.
7. **Page-level error banners** are only partially covered.

## Maintaining this map

- When adding a route in `App.tsx`, add a row to the **Route map** and a matching page test.
- When adding a new component under `frontend/src/components/`, add rows for its key states and a test under `frontend/src/components/__tests__/`.
- When a gap is closed, update the status from **Gap**/**Partial** to **Covered** and note the test file.
- Keep this document in sync with `frontend/vite.config.ts` and `frontend/package.json`; if the test command or environment changes, update the **How tests are run** and **Environment limits** sections.

## Validation record

- **Command:** `npm test` (run from `frontend/`), which executes Vitest in run mode.
- **Environment:** Node.js + jsdom per `frontend/vite.config.ts`; wallet and contract modules mocked.
- **Limits:** No real browser, wallet extension, or chain RPC is exercised. Network-dependent behavior is not verified by this suite.
- **Review:** This map is a documentation artifact; it introduces no executable behavior. Confirm accuracy against `frontend/src/App.tsx` and the test files listed above before merging.