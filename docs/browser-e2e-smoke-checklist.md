# Browser End-to-End Smoke Checklist

This checklist is the manual and semi-automated smoke pass for the Veritoken browser flows. It complements the Playwright specs under `tests/e2e/specs` and is intended for contributors validating a release candidate, a dependency bump, or a change that touches wallet, routing, form, or status behavior.

Use it together with:

- `tests/e2e/README.md` — how to install, configure, and run the Playwright suite.
- `tests/e2e/package.json` — the canonical Playwright commands referenced below.
- `frontend/src/testing/freighterApiMock.ts` and `e2eBridge.ts` — the in-browser wallet mock used by the specs.
- `freighter-shim.ts` — the shim that lets the frontend talk to the mock instead of the real Freighter extension.

> **Sensitive data:** every value used in this checklist is synthetic. Do not paste real wallet addresses, seed phrases, KYC documents, API keys, or personal data into screenshots, logs, or issue comments.

---

## 0. Preconditions

Before starting the smoke pass, confirm:

1. **Node and package manager** match the versions pinned in the repository (`package.json` `engines`, `.nvmrc` if present). Record the exact versions in the validation record at the bottom of this file.
2. **Dependencies installed** at the repo root and in `tests/e2e`:
   ```bash
   npm install
   npm --prefix tests/e2e install
   ```
3. **Playwright browsers installed**:
   ```bash
   npx --prefix tests/e2e playwright install --with-deps chromium
   ```
4. **Environment file** for the E2E run exists (see `tests/e2e/README.md` for the required variables). Use only synthetic values. Never commit `.env` files.
5. **Known environment limits** are understood (see [Environment limits](#environment-limits) below). Items that cannot run in the current environment must be marked `BLOCKED` with a reason, not `PASS`.

---

## 1. App load

| # | Check | Spec | Command |
|---|-------|------|---------|
| 1.1 | Frontend dev server or built bundle serves the app shell without console errors. | `tests/e2e/specs/app-load.spec.ts` (or the load spec present in the repo) | `npm --prefix tests/e2e run test:e2e -- app-load` |
| 1.2 | Landing route renders the expected heading and primary navigation. | same | same |
| 1.3 | Static assets (fonts, icons, manifest) return 200; no 404s in the network panel. | same | same |
| 1.4 | Reloading the page preserves the route and does not throw. | same | same |

Record: browser + version, base URL, and any console warnings that are expected (e.g. mock wallet notices).

---

## 2. Wallet mock connection

The specs do **not** use the real Freighter extension. They inject a mock through `freighter-shim.ts`, which loads `frontend/src/testing/freighterApiMock.ts` and wires it via `e2eBridge.ts`.

| # | Check | Spec | Command |
|---|-------|------|---------|
| 2.1 | Mock wallet is detected by the app on load (no "install Freighter" prompt). | `tests/e2e/specs/wallet-connect.spec.ts` | `npm --prefix tests/e2e run test:e2e -- wallet-connect` |
| 2.2 | Connecting the mock wallet returns a synthetic public key and shows the connected state. | same | same |
| 2.3 | Disconnecting returns the UI to the disconnected state. | same | same |
| 2.4 | Rejecting a connection request surfaces the expected error message and does not leave the UI in a loading state. | same | same |
| 2.5 | Network mismatch (mock set to a non-target network) shows the network warning. | same | same |

Notes:
- The mock public key is synthetic and defined in `freighterApiMock.ts`. Do not replace it with a real address.
- If a spec fails only because the mock was not injected, check that `e2eBridge.ts` is loaded before the app bundle in the test fixture.

---

## 3. Route navigation

| # | Check | Spec | Command |
|---|-------|------|---------|
| 3.1 | Direct navigation to each top-level route renders without a blank screen. | `tests/e2e/specs/navigation.spec.ts` | `npm --prefix tests/e2e run test:e2e -- navigation` |
| 3.2 | In-app navigation (header/footer links) updates the URL and view. | same | same |
| 3.3 | Browser back/forward restores the previous view. | same | same |
| 3.4 | Unknown route shows the not-found view (or redirects as designed). | same | same |
| 3.5 | Deep link to a protected route while disconnected redirects to connect. | same | same |

---

## 4. Form submission

Each form below has its own spec. Run them individually when triaging, or run the full suite for a release pass.

### 4.1 KYC submission

| # | Check | Spec | Command |
|---|-------|------|---------|
| 4.1.1 | Required-field validation blocks empty submit with inline errors. | `tests/e2e/specs/kyc.spec.ts` | `npm --prefix tests/e2e run test:e2e -- kyc` |
| 4.1.2 | Valid synthetic input submits and shows the pending state. | same | same |
| 4.1.3 | Rejected submission shows the error and preserves entered values. | same | same |

Use only synthetic names and placeholder document references. Do not upload real identity documents.

### 4.2 Carbon retire

| # | Check | Spec | Command |
|---|-------|------|---------|
| 4.2.1 | Amount validation rejects zero, negative, and non-numeric input. | `tests/e2e/specs/carbon-retire.spec.ts` | `npm --prefix tests/e2e run test:e2e -- carbon-retire` |
| 4.2.2 | Valid amount opens the confirmation dialog (see §5). | same | same |
| 4.2.3 | Successful retire updates the status view (see §6). | same | same |

### 4.3 Invoice lifecycle

| # | Check | Spec | Command |
|---|-------|------|---------|
| 4.3.1 | Create invoice with synthetic line items succeeds. | `tests/e2e/specs/invoice-lifecycle.spec.ts` | `npm --prefix tests/e2e run test:e2e -- invoice-lifecycle` |
| 4.3.2 | State transitions (draft → issued → paid, or the states defined in the contract) render the correct labels. | same | same |
| 4.3.3 | Invalid transition is blocked with a clear message. | same | same |

### 4.4 Compliance gate

| # | Check | Spec | Command |
|---|-------|------|---------|
| 4.4.1 | Action blocked by the compliance gate shows the gate message and does not submit. | `tests/e2e/specs/compliance-gate.spec.ts` | `npm --prefix tests/e2e run test:e2e -- compliance-gate` |
| 4.4.2 | Passing the gate (mock state) allows the action to proceed. | same | same |
| 4.4.3 | Gate status is reflected in the status view. | same | same |

Compliance wording is domain-sensitive. If a message changes, request review from a maintainer familiar with the compliance flow before merging.

### 4.5 Batch transfer

| # | Check | Spec | Command |
|---|-------|------|---------|
| 4.5.1 | Adding and removing recipients updates the batch list. | `tests/e2e/specs/batch-transfer.spec.ts` | `npm --prefix tests/e2e run test:e2e -- batch-transfer` |
| 4.5.2 | Validation rejects duplicate or malformed synthetic addresses. | same | same |
| 4.5.3 | Valid batch opens the confirmation dialog and completes against the mock. | same | same |

---

## 5. Confirmation dialogs

| # | Check | Spec | Command |
|---|-------|------|---------|
| 5.1 | Every destructive or value-moving action (carbon retire, invoice issue/pay, batch transfer) opens a confirmation dialog. | `tests/e2e/specs/confirmation-dialogs.spec.ts` | `npm --prefix tests/e2e run test:e2e -- confirmation-dialogs` |
| 5.2 | Cancel closes the dialog without submitting and preserves form state. | same | same |
| 5.3 | Confirm submits once (no double-submit on rapid clicks). | same | same |
| 5.4 | Dialog is keyboard-accessible (focus trap, Escape closes). | same | same |

---

## 6. Status views

| # | Check | Spec | Command |
|---|-------|------|---------|
| 6.1 | Pending, success, and failure states render distinct, correct labels. | `tests/e2e/specs/status-views.spec.ts` | `npm --prefix tests/e2e run test:e2e -- status-views` |
| 6.2 | Status persists across a page reload (where the design requires it). | same | same |
| 6.3 | Error states include a retry or recovery path. | same | same |
| 6.4 | Empty states render without layout breakage. | same | same |

---

## 7. Full-suite pass

For a release candidate, run the whole suite once and record the result:

```bash
npm --prefix tests/e2e run test:e2e
```

If `tests/e2e/package.json` defines a headed or UI mode script (e.g. `test:e2e:ui`), use it for local triage only; record the headless command as the canonical evidence.

---

## Known frontend gaps

Track these here so reviewers do not mistake a known gap for a regression:

- **Wallet mock only:** the suite exercises `freighterApiMock.ts` via `freighter-shim.ts` / `e2eBridge.ts`. Real Freighter extension behavior (popups, hardware wallets, network switching in the extension) is **not** covered by these specs and must be checked manually if the change touches wallet integration.
- **No live network calls:** contract interactions run against mocks or a local test network. Mainnet/testnet behavior is out of scope for this checklist.
- **KYC documents:** uploads use synthetic placeholders; real document handling and storage are not exercised.
- **Compliance gate:** the gate is driven by mock state. Changes to real compliance rules require a separate review and are not validated here.

Update this section whenever a gap is closed or a new one is discovered.

---

## Environment limits

- **Docker:** if the local environment cannot run Docker (e.g. sandboxed CI or a restricted workstation), any spec or script that depends on a containerized service must be marked `BLOCKED — Docker unavailable` rather than `PASS`. Note the limitation in the validation record.
- **Standalone Node:** the suite is designed to run with a standalone Node install and Playwright-managed browsers. If a managed browser cannot be downloaded (offline environment), record the Playwright version and mark browser-dependent items `BLOCKED`.
- **Network-dependent behavior:** do not mark any item `PASS` unless it was actually exercised in the recorded run. If a step requires network access that was unavailable, mark it `BLOCKED` with the reason.

---

## Validation record

Copy this block into the PR or issue comment for each smoke pass. Keep it short and factual.

```
Date:
Commit / branch:
Node version:
Playwright version:
Browser(s):
Command(s) run:
  - npm --prefix tests/e2e run test:e2e
Result: PASS / FAIL / PARTIAL
Blocked items (with reason):
Known gaps observed:
Reviewer (domain-sensitive items):
```

Example (synthetic):

```
Date: 2025-01-15
Commit / branch: main @ abc1234
Node version: 20.x
Playwright version: 1.x (from tests/e2e/package.json)
Browser(s): chromium (headless)
Command(s) run:
  - npm --prefix tests/e2e run test:e2e
Result: PARTIAL
Blocked items (with reason):
  - 4.4 compliance-gate: BLOCKED — Docker unavailable in this environment
Known gaps observed: none beyond §Known frontend gaps
Reviewer (domain-sensitive items): pending
```

---

## Cross-references

- `tests/e2e/README.md` — setup, environment variables, and how to run individual specs.
- `README.md` — repository overview and links to this checklist.
- `docs/` — other operating guides and checklists.
- `frontend/src/testing/freighterApiMock.ts`, `e2eBridge.ts`, `freighter-shim.ts` — wallet mock implementation used by the specs.
- `tests/e2e/specs/` — the Playwright specs mapped in each section above.