# Quarterly Repository Health Review

A repeatable checklist that maintainers run once a quarter to keep the
repository accurate and safe to contribute to. It covers six areas: stale docs,
dependencies, test gaps, release notes, open risks, and owner assignments.

The review produces a short record (see [Review record template](#review-record-template))
that is posted as a GitHub issue, so the next review can start from the last
one's follow-ups.

---

## When and who

| Item | Guidance |
| --- | --- |
| Cadence | Once per calendar quarter, and before any minor or major release. |
| Lead reviewer | A maintainer with write access. Rotate the role each quarter. |
| Time budget | About two to four hours. Open follow-up issues instead of fixing large items during the review. |
| Output | One issue titled `Repository health review — <YYYY> Q<n>`, labelled `documentation`, using the record template below. |

The review is read-only. It records findings and opens issues; fixes go
through normal pull requests. Do not change contract behavior as part of the
review.

---

## 1. Stale documentation

- [ ] Every link in the [README Documentation table](../README.md#documentation)
      points at a file that exists.
- [ ] Commands in [CONTRIBUTING.md](../CONTRIBUTING.md) (setup, test commands,
      Making Changes) still match the workflows in
      [`.github/workflows/`](../.github/workflows/) and the scripts in
      [`scripts/`](../scripts/).
- [ ] No page still tells contributors to use `wasm32-unknown-unknown`; the
      pinned target is `wasm32v1-none` (see
      [rust-toolchain.toml](../rust-toolchain.toml)).
- [ ] [docs/contract-api-reference.md](contract-api-reference.md) matches the
      public functions of each crate under `contracts/`. Spot-check at least
      one contract per review and note which one.
- [ ] Checklists and worksheets under `docs/` that name a file, script, or
      environment variable still name something that exists.

Useful commands (run from the repository root):

```bash
# Docs not touched in the last 6 months — candidates for a staleness check
for f in $(git ls-files 'docs/*.md' '*.md'); do
  echo "$(git log -1 --format=%cs -- "$f") $f"
done | sort | head -20

# Pages that still mention the old wasm target
grep -rln 'wasm32-unknown-unknown' --include='*.md' . | grep -v node_modules
```

Check relative links in any page you flag with the procedure in
[Checking Documentation Links](../CONTRIBUTING.md#checking-documentation-links).

---

## 2. Dependencies

The repository has these dependency manifests. Review each one.

| Area | Manifest | Lockfile |
| --- | --- | --- |
| Rust workspace (contracts and Rust test crates) | [Cargo.toml](../Cargo.toml) | `Cargo.lock` |
| Rust toolchain | [rust-toolchain.toml](../rust-toolchain.toml) | — |
| npm workspaces (`frontend`, `sdk`) | [package.json](../package.json) | `package-lock.json` |
| Deployment scripts | [deployment/scripts/package.json](../deployment/scripts/package.json) | `deployment/scripts/package-lock.json` |
| Event indexer | [services/event-indexer/package.json](../services/event-indexer/package.json) | its own lockfile, if present |
| Integration fixtures | [tests/integration/package.json](../tests/integration/package.json) | its own lockfile, if present |
| Browser E2E | [tests/e2e/package.json](../tests/e2e/package.json) | its own lockfile, if present |
| GitHub Actions | `uses:` lines in [`.github/workflows/`](../.github/workflows/) | — |

- [ ] Note the `soroban-sdk` version in use and whether a newer release
      exists. Do not upgrade during the review; open an issue.
- [ ] Run `npm audit` (or `npm audit --omit=dev`) in each npm directory above
      and record the count of high and critical advisories.
- [ ] Run `cargo tree -d` to list duplicate crate versions, if any.
- [ ] Check that every GitHub Action is pinned to a released major version
      (for example `actions/checkout@v4`) and that the same action uses the
      same version across workflows.
- [ ] Check the Node.js version used in workflows matches the documented
      minimum (Node.js ≥ 20 in [README.md](../README.md) and
      [CONTRIBUTING.md](../CONTRIBUTING.md)).

`npm audit` and checking for newer releases need network access. Record in
the review if they could not be run.

---

## 3. Test gaps

- [ ] Each contract crate in the
      [single contract crate commands](../CONTRIBUTING.md#single-contract-crate-commands)
      table still has a test module and runs in CI (`cargo test --features testutils`
      in [ci.yml](../.github/workflows/ci.yml)).
- [ ] New public contract functions added this quarter (see
      [CHANGELOG.md](../CHANGELOG.md) `[Unreleased]`) have at least one test.
- [ ] Suites that do **not** run in CI on every pull request are listed, with
      when they last ran. Today the lifecycle and E2E suites need Docker and
      built WASMs; see [tests/integration/README.md](../tests/integration/README.md)
      and [tests/e2e/README.md](../tests/e2e/README.md).
- [ ] Any test marked `#[ignore]`, `.skip`, or `.only` is listed with a reason:

  ```bash
  grep -rnE '#\[ignore\]|\.(skip|only)\(' contracts sdk/src frontend/src tests \
    --include='*.rs' --include='*.ts' --include='*.tsx' | grep -v node_modules
  ```

- [ ] Recurring CI failures or flaky jobs from the last quarter are listed,
      with a link to an example run.

---

## 4. Release notes

- [ ] The `[Unreleased]` section of [CHANGELOG.md](../CHANGELOG.md) describes
      every merged user-facing change since the last release.
- [ ] The latest released version in `CHANGELOG.md` matches the `version` in
      each `contracts/*/Cargo.toml` (`bash scripts/check-release-version.sh`
      checks this locally; CI runs it in the `release-version` job).
- [ ] The latest GitHub release exists for the latest `vX.Y.Z` tag and has
      WASM artifacts attached (see [docs/release-process.md](release-process.md)).
- [ ] If more than one quarter has passed since the last release and
      `[Unreleased]` has entries, decide whether to cut a release and record
      the decision.

---

## 5. Open risks

- [ ] Open issues labelled `security` (see
      [Issue Triage Workflow](../.github/triage-workflow.md)) are listed with
      their age and owner. Do not copy vulnerability details into the review
      record; link the issue.
- [ ] Items from the [Security Review Checklist](security-checklist.md) that
      were found but not yet fixed are tracked in an issue.
- [ ] Workflow permissions still match
      [docs/github-actions-permissions.md](github-actions-permissions.md); any
      new write scope is explained there.
- [ ] Contract WASM sizes are still within budget
      ([docs/contract-size-budget.md](contract-size-budget.md)); note any
      contract within 10% of its limit.
- [ ] Deployment and incident procedures
      ([incident-response.md](incident-response.md),
      [rollback-and-recovery.md](rollback-and-recovery.md)) still name roles and
      scripts that exist. Record the date of the last
      [emergency pause drill](emergency-pause-drill.md), if one was run.

---

## 6. Owner assignments

The repository has no `CODEOWNERS` file. Ownership is set by the review teams
in the [Issue Triage Workflow](../.github/triage-workflow.md#escalation-pathways).

- [ ] Each team listed there (Smart Contract, Frontend, Integration, Security
      lead) has at least one active maintainer. Record team names or GitHub
      handles only, not personal contact details.
- [ ] Open issues older than one quarter with no assignee are listed, and
      either assigned, relabelled, or closed.
- [ ] Open pull requests with no review activity for 30 days or more are
      listed.
- [ ] If an owner has stepped away, the replacement is recorded in the
      triage workflow in a follow-up pull request.

With the GitHub CLI (needs network access and repository read permission):

```bash
gh issue list --state open --search "no:assignee sort:created-asc" --limit 50
gh issue list --state open --label security
gh pr list --state open --search "sort:updated-asc" --limit 20
```

---

## Review record template

Copy this into the review issue.

```markdown
# Repository health review — <YYYY> Q<n>

**Reviewer:** @<handle>
**Date:** <YYYY-MM-DD>
**Commit reviewed:** `<short SHA of main>`
**Previous review:** #<issue number> (or "first review")

## Summary
<Two or three sentences: overall health and the most important follow-up.>

## Findings

| Area | Status | Notes | Follow-up issue |
| --- | --- | --- | --- |
| Stale docs | ✅ / ⚠️ / ❌ | | |
| Dependencies | ✅ / ⚠️ / ❌ | | |
| Test gaps | ✅ / ⚠️ / ❌ | | |
| Release notes | ✅ / ⚠️ / ❌ | | |
| Open risks | ✅ / ⚠️ / ❌ | | |
| Owner assignments | ✅ / ⚠️ / ❌ | | |

## Follow-ups from the previous review
- [ ] #<issue> — <done / still open / dropped, and why>

## Not checked
<Anything skipped and why, e.g. "npm audit not run — no network access".>
```

Status key: ✅ no action needed, ⚠️ minor follow-up opened, ❌ needs attention
before the next release.

---

## Assumptions

- The review is done by hand; no new automation was added for it. A scheduled
  workflow that opens the review issue automatically was considered but not
  added, to avoid giving a workflow `issues: write` permission (see
  [docs/github-actions-permissions.md](github-actions-permissions.md)).
- Commands above are read-only. None of them deploy, sign, or need secrets.
