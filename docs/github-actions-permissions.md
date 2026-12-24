# GitHub Actions Permissions Review

This page records the `GITHUB_TOKEN` permissions, secrets, and GitHub
Environments used by every workflow in [`.github/workflows/`](../.github/workflows/),
and the least-privilege permissions each one actually needs. Use it when you
add or change a workflow, and when you review a pull request that touches
`.github/workflows/`.

This is a review record, not a change to the workflows. Every workflow keeps its
current behavior. Findings that would change a workflow file are listed under
[Findings and recommendations](#findings-and-recommendations) for a maintainer
to decide on.

---

## How GitHub applies workflow permissions

These are the GitHub rules that the review below relies on:

- If a workflow (or job) has **no `permissions:` key**, its `GITHUB_TOKEN` gets
  the repository's default token permissions, set under
  *Settings → Actions → General → Workflow permissions*. That default is either
  "Read repository contents and packages" (read-only) or "Read and write".
- If a workflow or job **declares `permissions:`**, every scope it does not list
  is set to `none`. Listing `contents: write` alone therefore removes, for
  example, `actions: read`.
- Workflows triggered by `pull_request` from a **fork** always get a read-only
  token and no repository or environment secrets, whatever the workflow file
  says.
- A job that names an `environment:` can read that environment's secrets only
  after the environment's protection rules (required reviewers, branch rules)
  pass.

---

## Workflow inventory

"Declared" is what the workflow file says today. "Least privilege" is the
smallest set of scopes the workflow's steps need, worked out from the steps
listed in the last column.

| Workflow | Trigger | Declared permissions | Least privilege | Secrets / environment | Steps that need the token |
| --- | --- | --- | --- | --- | --- |
| [`build.yml`](../.github/workflows/build.yml) | `push`, `pull_request` (all branches) | none (repo default) | `contents: read` | none | `actions/checkout`, `actions/upload-artifact`, `actions/download-artifact` (same run) |
| [`ci.yml`](../.github/workflows/ci.yml) | `push` / `pull_request` to `main`, `master` | none (repo default) | `contents: read` | none | `actions/checkout`, `actions/upload-artifact` |
| [`e2e.yml`](../.github/workflows/e2e.yml) | `pull_request` to `main`, `master` | none (repo default) | `contents: read`, `actions: read` | none | `actions/checkout`; `dawidd6/action-download-artifact` reads artifacts from another workflow (`build.yml`) |
| [`integration.yml`](../.github/workflows/integration.yml) | `pull_request` to `main`, `master` | none (repo default) | `contents: read`, `actions: read` | none | `actions/checkout`; `dawidd6/action-download-artifact` from `build.yml` |
| [`integration-fixtures.yml`](../.github/workflows/integration-fixtures.yml) | `pull_request`, `push` (path filtered), `workflow_dispatch` | none (repo default) | `contents: read` | none | `actions/checkout` |
| [`deployment-suite.yml`](../.github/workflows/deployment-suite.yml) | `pull_request`, `push` (path filtered), `workflow_dispatch` | none (repo default) | `contents: read` | none | `actions/checkout` |
| [`deploy-testnet.yml`](../.github/workflows/deploy-testnet.yml) | `push` to `main`, `master` | `contents: write`, `statuses: write` | `contents: write`, `statuses: write`, `actions: read` | `TESTNET_DEPLOYER_SECRET`; environment `testnet` | `git push` of the testnet manifest (`contents: write`); `actions/github-script` `createCommitStatus` on failure (`statuses: write`); `dawidd6/action-download-artifact` from `build.yml` (`actions: read`) |
| [`deploy-mainnet.yml`](../.github/workflows/deploy-mainnet.yml) | `workflow_dispatch` (input `sha`) | `contents: write` (whole workflow) | job `validate-testnet-manifest`: `contents: read`; job `deploy-mainnet`: `contents: write`, `actions: read` | `MAINNET_DEPLOYER_SECRET`; environment `mainnet` (manual approval gate) | `git push origin main` of the mainnet manifest (`contents: write`); `dawidd6/action-download-artifact` from `build.yml` (`actions: read`) |
| [`release.yml`](../.github/workflows/release.yml) | `push` of tags | `contents: write` | `contents: write` | none beyond `GITHUB_TOKEN` | `softprops/action-gh-release` creates the release and uploads WASM files |

### Write scopes

Only three workflows need a write scope. Each one is listed here so a reviewer
can check that no other workflow gains one.

| Workflow | Write scope | Why it is needed | What limits it |
| --- | --- | --- | --- |
| `deploy-testnet.yml` | `contents: write` | Commits `deployment/manifests/testnet-<sha>.json` and pushes it to the branch that triggered the run | Runs only on `push` to `main` / `master`, never on pull requests; `testnet` environment; `concurrency: deploy-testnet` |
| `deploy-testnet.yml` | `statuses: write` | Posts a `deploy/testnet` failure commit status | Same as above; only runs `if: failure()` |
| `deploy-mainnet.yml` | `contents: write` | Commits `deployment/manifests/mainnet-<sha>.json` and pushes it to `main` | Manual `workflow_dispatch` only; `mainnet` environment approval gate; requires a committed testnet manifest for the same SHA |
| `release.yml` | `contents: write` | Creates the GitHub release and attaches WASM artifacts | Runs only when a tag is pushed, which needs write access to the repository |

No workflow needs `packages`, `pull-requests`, `issues`, `id-token`,
`deployments`, or `checks` write access.

### Secrets

| Secret | Used by | Scope |
| --- | --- | --- |
| `TESTNET_DEPLOYER_SECRET` | `deploy-testnet.yml` (funding check, deploy) | Should be an environment secret on `testnet` |
| `MAINNET_DEPLOYER_SECRET` | `deploy-mainnet.yml` (funding check, deploy) | Should be an environment secret on `mainnet`, so it is readable only after approval |
| `GITHUB_TOKEN` | all workflows (automatic) | Limited by the permissions above |

No pull-request-triggered workflow reads a repository secret. See
[secret-safe-deployment.md](secret-safe-deployment.md) for how deployer keys
should be created and stored.

---

## Findings and recommendations

These were found by reading the workflow files. They have not been applied,
because each one changes what a workflow can do and should be approved by a
maintainer first.

1. **Six workflows rely on the repository default token.** `build.yml`,
   `ci.yml`, `e2e.yml`, `integration.yml`, `integration-fixtures.yml`, and
   `deployment-suite.yml` declare no `permissions:`. If the repository default
   is "Read and write", these get write access they never use. Recommended:
   add a top-level block to each:

   ```yaml
   permissions:
     contents: read
   ```

   and, for `e2e.yml` and `integration.yml`, also `actions: read` (see 2).

2. **Cross-workflow artifact download may lack `actions: read`.**
   `deploy-testnet.yml` and `deploy-mainnet.yml` declare `permissions:` without
   `actions: read`, so their token has `actions: none`.
   `dawidd6/action-download-artifact` uses the token to list `build.yml` runs and
   download their artifacts. If that call is refused, the step fails silently
   (`continue-on-error: true`) and the job rebuilds the WASMs instead. The
   deploy still works, but it may not deploy the exact artifact `build.yml`
   produced. Recommended: add `actions: read` to both workflows.

3. **`deploy-mainnet.yml` grants `contents: write` to the validation job.**
   The permission is declared at workflow level, so `validate-testnet-manifest`,
   which only reads a file, also gets write access. Recommended: set
   `contents: read` at workflow level and grant `contents: write` (plus
   `actions: read`) only on the `deploy-mainnet` job.

4. **Manifest pushes depend on branch protection settings.** Both deploy
   workflows push a commit with `GITHUB_TOKEN`. If `main` requires pull requests
   or status checks, that push is refused and the manifest is not committed
   (for testnet this also means `deploy-mainnet.yml` cannot find the manifest
   later). This is not a permissions bug, but reviewers should check it
   whenever branch protection changes.

5. **Environments are the real gate for deployer secrets.** The deploy
   workflows reference `testnet` and `mainnet` environments. Their protection
   rules are configured in repository settings, not in the repository, so this
   review cannot confirm them. A maintainer should confirm that `mainnet` has
   required reviewers and that both deployer secrets are environment secrets,
   not repository secrets.

---

## Review checklist for workflow changes

Use this when a pull request adds or edits a file in `.github/workflows/`.

- [ ] The workflow declares a top-level `permissions:` block.
- [ ] Every scope above `read` has a comment that says which step needs it.
- [ ] Write scopes are granted on the job that needs them, not the whole
      workflow, when other jobs in the workflow only read.
- [ ] Any step that downloads artifacts from **another** workflow has
      `actions: read`.
- [ ] No workflow triggered by `pull_request_target` or `workflow_run` checks
      out and runs pull request code with a write token or secrets.
- [ ] Secrets are passed through `env:` on the step that needs them, not at
      workflow or job level.
- [ ] Deployer secrets are read only in jobs that name a protected
      `environment:`.
- [ ] The [workflow inventory](#workflow-inventory) above is updated in the same
      pull request.

---

## How this review was done

- **Procedure:** read every file in `.github/workflows/` and listed each
  `permissions:` block, `environment:`, `secrets.*` reference, and step that
  uses the token (checkout, artifact upload/download, `git push`,
  `actions/github-script`, `softprops/action-gh-release`). To repeat it:

  ```bash
  grep -nE 'permissions:|contents:|statuses:|actions:|environment:|secrets\.|git push|github-script|action-gh-release|download-artifact' \
    .github/workflows/*.yml
  ```

- **Not verified:** the repository's default workflow permission, branch
  protection rules, and environment protection rules. These live in GitHub
  settings and could not be read from the repository. No workflow was run as
  part of this review.
- **Alternatives considered:** editing the workflow files directly was not
  chosen, because the findings change token scopes on deploy and release
  workflows and should be approved by a maintainer. Adding an automated
  workflow linter was not chosen to avoid new tooling.

Related: [release-process.md](release-process.md),
[deployment-automation.md](deployment-automation.md),
[secret-safe-deployment.md](secret-safe-deployment.md),
[security-checklist.md](security-checklist.md).
