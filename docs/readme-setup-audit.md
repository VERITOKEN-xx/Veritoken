# README Setup Instructions Audit

This record checks every prerequisite, command, target name, port, and next
step in the [README Quick Start](../README.md#quick-start) against the files
that implement them. Repeat the audit when `scripts/setup-local.sh`,
`scripts/deploy.sh`, `docker-compose.yml`, `rust-toolchain.toml`, or the root
`package.json` changes.

---

## How to repeat this audit

1. Read the README sections **Quick Start**, **Docker**, **Build contracts
   only**, and **Run tests**.
2. For each line, open the source of truth listed in the tables below and
   confirm the name, flag, path, or port matches.
3. Mark each row **Match**, **Fixed** (README changed in the same pull
   request), or **Open** (needs a maintainer decision).
4. Update the [Audit record](#audit-record) at the end of this file.

Do not mark a row as verified by execution unless you ran it. This audit is a
read-only comparison; see [Environment limits](#environment-limits).

---

## Prerequisites

| README statement | Source of truth | Result |
| --- | --- | --- |
| Rust | `scripts/setup-local.sh` checks `cargo`; `rust-toolchain.toml` pins channel `stable` with `rustfmt` and `clippy` | Match |
| `wasm32v1-none` target | `rust-toolchain.toml` `targets = ["wasm32v1-none"]`; `setup-local.sh` adds it if missing | Match |
| Stellar CLI | `setup-local.sh` checks `stellar` | Match |
| Node.js ≥ 20 | `setup-local.sh` hint "(>=20 required)"; `Dockerfile` installs Node.js 20 | Match |
| Python 3 | `setup-local.sh` checks `python3` and exits if any tool is missing | **Fixed** — was not listed in the README |
| Docker path needs no local Rust or Node.js | [docker-environment.md — Prerequisites](docker-environment.md#prerequisites): Docker ≥ 24 or Docker Engine + Compose v2 | **Fixed** — README now states the Docker requirement next to the other prerequisites |

## Local bootstrap commands

| README command | Source of truth | Result |
| --- | --- | --- |
| `bash scripts/setup-local.sh` | Script exists; default identity `veritoken-dev`, default network `testnet` | Match |
| `bash scripts/setup-local.sh --deploy` | Flag `--deploy` runs `STELLAR_NETWORK="$NETWORK" bash scripts/deploy.sh "$IDENTITY"` | Match |
| `--identity` / `--network` must be reused for a later deployment | Flags `--identity NAME`, `--network testnet\|standalone` | Match |
| `--docker` starts the frontend and does not deploy, even with `--deploy` | Docker branch exits before the deploy step | Match |
| `STELLAR_NETWORK=testnet bash scripts/deploy.sh veritoken-dev` | `deploy.sh` reads `STELLAR_NETWORK` (default `testnet`) and writes `frontend/.env` (`FRONTEND_ENV_FILE`) | Match |
| `cd frontend && npm run dev` / `npm --workspace frontend run dev` | `frontend/package.json` `"dev": "vite"`; root `package.json` workspaces `frontend`, `sdk` | Match |
| Frontend URL | Vite default port; `docker-compose.yml` maps `5173:5173`; `setup-local.sh --docker` prints `http://localhost:5173` | **Fixed** — README did not state the port |
| `frontend/.env` created from template | `frontend/.env.example` exists; copied by `setup-local.sh` | Match |

## Docker commands

| README command | Source of truth | Result |
| --- | --- | --- |
| `cp .env.docker.example .env.docker` | `.env.docker.example` exists at the repository root | Match |
| `docker compose --env-file .env.docker up --build` | `docker-compose.yml` at the repository root | Match |
| `bash scripts/docker-health.sh` | Script exists | Match |
| Stellar node port | `docker-compose.yml` maps `8000:8000` | Match (documented in [docker-environment.md](docker-environment.md)) |

## Build, test, and CLI commands

| README command | Source of truth | Result |
| --- | --- | --- |
| `cargo build --release --target wasm32v1-none` | `rust-toolchain.toml` target | Match |
| `cargo test --features testutils` | Same command printed by `setup-local.sh` summary | Match |
| `cargo test -p smoke-tests` | `tests/smoke` crate | Match |
| `bash scripts/veritoken-cli.sh help` | `help` subcommand prints usage | Match |
| `veritoken-cli.sh kyc approve <addr> 1 0 US` | Header: `kyc approve <addr> <tier> <expiry> <jur>` | Match |
| `veritoken-cli.sh kyc check <addr>` | `kyc check` subcommand | Match |
| `veritoken-cli.sh compliance pause` | `compliance pause` subcommand | Match |
| `veritoken-cli.sh compliance blocklist add <addr>` | `compliance blocklist add` subcommand | Match |
| `veritoken-cli.sh test` / `sdk-test` | `test` and `sdk-test` subcommands | Match |

## Open items

These need a maintainer decision and were not changed in this audit.

| Item | Detail | Suggested action |
| --- | --- | --- |
| Clone URL | README, CONTRIBUTING.md, SECURITY.md, and CHANGELOG.md use `https://github.com/abore9769/Veritoken`. The repository is now hosted at `VERITOKEN-xx/Veritoken`. GitHub redirects transferred repositories, so the command still works if the old URL redirects. | Confirm the canonical URL, then update all four files in one change. |
| Unrelated content in README | After the **About** section, `README.md` contains about 2,800 lines of appended diagnostic write-ups (for example a TypeScript TS5095 guide) that are not about Veritoken setup. | Move any still-relevant material under `docs/` and remove the rest from README. |

### Fixed outside README

- [docker-environment.md — Troubleshooting](docker-environment.md#troubleshooting)
  told readers to run `cargo check --target wasm32-unknown-unknown`. The
  container and `docker-compose.yml` use `wasm32v1-none`, so the command now
  uses `wasm32v1-none`.

## Environment limits

- This audit compared files only. No command in the README was executed:
  no build, no tests, no Docker stack, and no testnet deployment.
- Friendbot funding, testnet RPC availability, and Freighter behavior depend on
  external services and are **not verified** here.

## Audit record

| Field | Value |
| --- | --- |
| Date | 2026-12-21 |
| Scope | README **Quick Start**, **Docker**, **Build contracts only**, **Run tests** |
| Files compared | `README.md`, `scripts/setup-local.sh`, `scripts/deploy.sh`, `scripts/veritoken-cli.sh`, `docker-compose.yml`, `Dockerfile`, `rust-toolchain.toml`, `package.json`, `frontend/package.json`, `docs/docker-environment.md` |
| Method | Read-only line-by-line comparison |
| README changes | Added Python 3 and the Docker requirement to prerequisites; stated the frontend URL `http://localhost:5173`; linked this audit and the troubleshooting decision tree |
| Open items | 2 (clone URL, unrelated README content) |
