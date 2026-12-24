# Secret-Safe Deployment Audit Template

This document is a repeatable audit template for verifying that a deployment of Veritoken does not leak secrets, credentials, or personal data through shell history, environment files, CI logs, command output, or build artifacts.

It is intended to be completed by the contributor performing a deployment and reviewed by a second contributor before the deployment is considered complete. Copy the checklist into the deployment issue or pull request, fill in every field, and attach the validation evidence described in [Validation Evidence](#validation-evidence).

> **Scope:** This template covers secret handling only. It does not replace the security reporting process in [`SECURITY.md`](../SECURITY.md), the deployment procedures in [`docs/deployment-automation.md`](./deployment-automation.md), or the Docker environment reference in [`docs/docker-environment.md`](./docker-environment.md).

---

## 1. Preconditions

Confirm the following before starting the audit. Record the commit SHA and environment name in the sign-off section.

- [ ] You are on the intended commit. Record the full SHA (`git rev-parse HEAD`).
- [ ] You are using the intended environment (e.g. `staging`, `production`). Record the environment name.
- [ ] You have read [`docs/deployment-automation.md`](./deployment-automation.md) and [`docs/docker-environment.md`](./docker-environment.md).
- [ ] You have read [`SECURITY.md`](../SECURITY.md) and know how to report a suspected leak.
- [ ] You have a second contributor available to review this audit.

---

## 2. Shell History

Secrets pasted or exported inline on a command line are written to shell history files (for example `~/.bash_history`, `~/.zsh_history`) and may be captured by terminal scrollback or session recordings.

### Rules

- Do **not** export secrets inline on the command line. Use the repository's environment loader instead of `export KEY=value`.
- Prefer loading secrets from a gitignored environment file via `scripts/load-env.sh` (see [Environment Files](#3-environment-files)).
- If a secret was ever typed inline, treat it as compromised: rotate it and clear the affected history entry.

### Checklist

- [ ] No secrets were exported inline during this deployment.
- [ ] If any secret was typed inline, it has been rotated and the history entry cleared.
- [ ] Shell history was reviewed for the deployment session and contains no secret values.

### Reviewing and clearing history

Review recent history for the current session (example uses a synthetic placeholder, not a real value):

```bash
# Review the last 200 commands for anything that looks like a secret assignment
history 200 | grep -Ei '(export|set) +[A-Z0-9_]*(KEY|TOKEN|SECRET|PASSWORD|PASS|PRIVATE)'
```

If a match is found, rotate the secret first, then remove the offending line from your history file. Do **not** paste the matched line into the audit record — record only that a match was found and that the secret was rotated.

> **Note:** Clearing history is best-effort. Treat any secret that appeared on a command line as exposed and rotate it regardless of whether the history entry was removed.

---

## 3. Environment Files

Environment files hold runtime configuration and, in some setups, secrets. They must never be committed to the repository.

### Files in scope

| File | Purpose | Must be gitignored | Must never be committed |
| --- | --- | --- | --- |
| `.env.docker` | Docker Compose runtime environment (see `.env.docker.example`) | Yes | Yes |
| `frontend/.env` | Frontend build/runtime environment | Yes | Yes |
| `.env` (repo root, if present) | Local development environment | Yes | Yes |

The example files (`.env.docker.example`, and any `*.env.example`) are safe to commit because they contain only placeholders. Real values belong only in the gitignored files above.

### Checklist

- [ ] `.env.docker` exists locally and is **not** tracked by git.
- [ ] `frontend/.env` exists locally (if used) and is **not** tracked by git.
- [ ] `.gitignore` covers `.env.docker`, `frontend/.env`, and any other local `.env` files.
- [ ] `git status` shows no untracked or modified environment files staged for commit.
- [ ] No real secret values appear in `.env.docker.example` or any committed example file.

### Verification commands

```bash
# Confirm the environment files are ignored (should print a path for each)
git check-ignore -v .env.docker frontend/.env

# Confirm no environment file is tracked (should print nothing)
git ls-files | grep -E '(^|/)\.env(\.docker)?$'

# Confirm no environment file is staged (should print nothing)
git diff --cached --name-only | grep -E '(^|/)\.env(\.docker)?$'
```

If `git ls-files` prints a path, the file is tracked and must be removed from the index (`git rm --cached <path>`) and its contents rotated.

---

## 4. CI Logs

CI logs are often retained and visible to a wider audience than the deployment operator. Secret values must not appear in logs, even in debug output.

### Rules

- Do not enable verbose or debug logging that prints environment variables, request headers, or tokens.
- Do not `echo`, `cat`, or `env` secret-bearing files or variables in CI steps.
- Mask secrets using the CI provider's secret-masking feature, and still avoid printing them.
- Review the workflow run log after the run completes and before sharing it.

### Checklist

- [ ] No CI step prints secret values, tokens, or credentials.
- [ ] Debug/verbose logging is disabled for secret-bearing steps.
- [ ] The completed workflow run log was reviewed and contains no secret values.
- [ ] If a secret appeared in a log, it has been rotated and the log retention addressed per [`SECURITY.md`](../SECURITY.md).

### Reviewing a workflow run log

Open the workflow run in the CI provider's UI and search the log for the names of secret-bearing variables (for example `PRIVATE_KEY`, `API_TOKEN`, `DATABASE_URL`). A match on the **variable name** in a non-secret context (such as a step title) is acceptable; a match on a **value** is not.

Record the workflow run URL and the result of the review in the sign-off section. Do not paste log excerpts that contain secret values into the audit record.

---

## 5. Command Output

Deployment commands, scripts, and one-off checks can print secrets or personal data to the terminal or to captured output.

### Rules

- Redact keys, tokens, passwords, and personal data before sharing command output in issues, pull requests, or chat.
- Prefer commands that print only non-sensitive summaries (counts, statuses, hashes) over commands that dump full configuration.
- When a command must print a sensitive value for verification, compare a hash or last-few-characters fingerprint instead of the full value.

### Redaction examples

Use synthetic placeholders in any shared output. Never paste a real value, even a partial one.

```text
# Before (do not share)
DATABASE_URL=postgres://user:REDACTED@db.internal:5432/app
API_TOKEN=REDACTED

# After (safe to share)
DATABASE_URL=postgres://user:<redacted>@db.internal:5432/app
API_TOKEN=<redacted>
```

To verify a secret is present without revealing it, compare a fingerprint:

```bash
# Prints a short SHA-256 prefix of the value; safe to share
printf '%s' "$API_TOKEN" | sha256sum | cut -c1-12
```

### Checklist

- [ ] All command output shared in the audit record is redacted.
- [ ] No keys, tokens, passwords, or personal data appear in shared output.
- [ ] Sensitive values were verified by fingerprint or hash, not by printing the full value.

---

## 6. Artifact Provenance

Deployment artifacts (container images, build bundles, release archives) must be traceable to a specific commit and workflow run so a reviewer can reproduce or verify the build.

### Required provenance fields

Record the following for every artifact produced by this deployment:

| Field | Description | Example (synthetic) |
| --- | --- | --- |
| Commit SHA | Full SHA of the built commit | `0000000000000000000000000000000000000000` |
| Workflow run | CI workflow run URL or ID | `https://ci.example.invalid/runs/000000` |
| Artifact name | Image tag or bundle filename | `veritoken-app:0.0.0-audit` |
| Checksum | SHA-256 of the artifact | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| Build environment | Environment the artifact was built for | `staging` |

### Checklist

- [ ] Commit SHA recorded for every artifact.
- [ ] Workflow run URL or ID recorded for every artifact.
- [ ] SHA-256 checksum recorded for every artifact.
- [ ] Artifact was built from the recorded commit and workflow run (no local uncommitted changes).

### Computing a checksum

```bash
# For a file artifact
sha256sum <artifact-file>

# For a container image (prints the image digest)
docker image inspect --format '{{index .RepoDigests 0}}' <image>
```

---

## 7. Audit Record

Copy this section into the deployment issue or pull request and fill it in. Use synthetic or redacted values only.

```text
## Secret-Safe Deployment Audit

- Environment: <staging|production>
- Commit SHA: <full SHA>
- Workflow run: <URL or ID>
- Deployment date (UTC): <YYYY-MM-DD>

### Artifacts
| Artifact | Checksum (SHA-256) | Workflow run |
| --- | --- | --- |
| <name> | <checksum> | <URL or ID> |

### Checklist results
- [ ] Shell history reviewed; no inline secret exports
- [ ] Environment files gitignored and untracked
- [ ] CI logs reviewed; no secret values
- [ ] Command output redacted
- [ ] Artifact provenance recorded

### Validation evidence
- `git check-ignore -v .env.docker frontend/.env` → <result>
- `git ls-files | grep -E '(^|/)\.env(\.docker)?$'` → <result>
- `git diff --cached --name-only | grep -E '(^|/)\.env(\.docker)?$'` → <result>
- CI log review → <result>
- Checksum command → <result>

### Notes and assumptions
<Record any assumptions, environment limits, or deviations here.>
```

---

## 8. Review Sign-Off

A second contributor must review this audit before the deployment is considered complete. The reviewer confirms that the checklist is complete, the evidence is redacted, and the provenance is recorded.

| Role | Name / handle | Date (UTC) | Confirmation |
| --- | --- | --- | --- |
| Deployment operator | | | Checklist completed and evidence attached |
| Reviewer | | | Evidence reviewed; no secrets present; provenance verified |

> **Security-sensitive language:** Statements in this audit about secret handling, rotation, and exposure should be cautious and factual. If a secret may have been exposed, rotate it and follow [`SECURITY.md`](../SECURITY.md) rather than asserting that no exposure occurred.

---

## 9. Validation Evidence

Record the exact commands run and their results (redacted) in the audit record. The commands below are the minimum set for this template; run them from the repository root.

```bash
# 1. Confirm environment files are ignored
git check-ignore -v .env.docker frontend/.env

# 2. Confirm no environment file is tracked
git ls-files | grep -E '(^|/)\.env(\.docker)?$'

# 3. Confirm no environment file is staged
git diff --cached --name-only | grep -E '(^|/)\.env(\.docker)?$'

# 4. Record the commit SHA
git rev-parse HEAD

# 5. Compute an artifact checksum (replace with the real artifact path)
sha256sum <artifact-file>
```

### Environment limits

- Commands 1–3 require a local checkout with the repository's `.gitignore` in effect.
- Command 5 requires the artifact to be present locally or downloadable from the recorded workflow run.
- CI log review requires access to the CI provider's run log; record the run URL and the review result rather than pasting log contents.
- Network-dependent steps (workflow run access, artifact download) are not verified by this template and must be confirmed by the operator in the audit record.

---

## Related Documentation

- [`docs/deployment-automation.md`](./deployment-automation.md) — deployment procedures and automation.
- [`docs/docker-environment.md`](./docker-environment.md) — Docker environment configuration and `.env.docker` usage.
- [`SECURITY.md`](../SECURITY.md) — security policy and how to report a suspected secret exposure.
- `.env.docker.example` — placeholder environment file for Docker Compose.
- `scripts/load-env.sh` — environment loader used instead of inline `export`.
- `scripts/deploy.sh` — deployment entry point.
</｜｜DSML｜｜ parameter>
</｜｜DSML｜｜ invoke>
</｜｜DSML｜｜ calls>