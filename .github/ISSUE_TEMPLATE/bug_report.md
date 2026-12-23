---
name: Bug Report
about: Create a report to help us improve
title: ''
labels: bug
assignees: ''
---

## Steps to Reproduce
<!-- Detailed steps to reproduce the anomaly. -->
1.
2.
3.

## Current Behavior
<!-- What is happening right now? -->

## Expected Behavior
<!-- What should be happening? -->

## Environment Configuration
<!-- See docs/bug-reproduction-checklist.md for where to find each value.
     Write "n/a" for fields that do not apply. -->
- **Veritoken commit or release:** <!-- e.g. output of `git rev-parse --short HEAD`, or v0.1.0 -->
- **Area:** <!-- contracts / frontend / sdk / deployment / docs -->
- **Stellar network:** <!-- testnet / mainnet / futurenet / standalone -->
- **Contract ID(s):** <!-- public C... address of the affected contract -->
- **Transaction hash:** <!-- if a transaction was submitted -->
- **SDK version:** <!-- `version` in sdk/package.json, plus the resolved @stellar/stellar-sdk version -->
- **Wallet and version:** <!-- e.g. Freighter x.y.z -->
- **Browser and version:**
- **OS:**
- **Node version:**
- **Stellar CLI / Rust toolchain version:** <!-- `stellar --version`, `rustc --version` -->

## Logs and Error Output
<!-- Paste the exact error text, browser console output, or CLI output.
     Redact secrets and personal data first (see below). -->
```text

```

## Sensitive Data
<!-- Please keep reports privacy-conscious. Follow the redaction rules in docs/bug-reproduction-checklist.md. -->
- **Do not include** private keys, secret keys, seed phrases, or unnecessary personal data (e.g., KYC workflow context beyond what is needed to describe the issue).
- **Public chain identifiers** such as public account addresses and transaction IDs may be shared when needed for diagnosis.
- **Sensitive vulnerabilities** (e.g., anything involving key handling or data exposure) should be reported privately via the process described in [SECURITY.md](../../SECURITY.md) rather than in this public issue.