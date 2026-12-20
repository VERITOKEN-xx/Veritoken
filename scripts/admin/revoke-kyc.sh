#!/usr/bin/env bash
# Revoke KYC approval for a subject address.
#
# Purpose:
#   Calls the KYC registry contract's `revoke` entry point to revoke the KYC
#   approval previously granted to a subject address. This is an admin-only
#   action and is not reversible by this script; re-approval requires a
#   separate admin flow.
#
# Usage:
#   bash scripts/admin/revoke-kyc.sh <subject_address>
#
# Arguments:
#   <subject_address>  Stellar address of the subject whose KYC approval should
#                      be revoked (required).
#
# Environment / configuration:
#   The script sources frontend/.env when present (if the file exists), then
#   reads the following variables:
#     VITE_KYC_REGISTRY_ID  Contract ID of the KYC registry (required; no
#                           default is provided).
#     VITE_STELLAR_NETWORK  Stellar network to target (default: testnet).
#     ADMIN_IDENTITY        Stellar CLI identity used as the source account
#                           (default: alice).
#     ADMIN_ADDR            Verifier address passed to the contract. When
#                           unset, it is resolved from ADMIN_IDENTITY via
#                           `stellar keys address`.
#
# Dry-run / confirmation:
#   This script has NO dry-run mode and NO interactive confirmation prompt.
#   Running it submits a real transaction to the configured network
#   immediately. Verify the subject address, network, and identity before
#   running.
#
# Expected output:
#   - A progress line: "==> Revoking KYC for <subject_address>..."
#   - The `stellar contract invoke` output for the `revoke` call (transaction
#     result / errors from the Stellar CLI).
#   - A final line: "Done." on success.
#   On failure, the script exits non-zero (set -euo pipefail) and the CLI
#   error is printed.
#
# Example:
#   bash scripts/admin/revoke-kyc.sh GA...

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

SUBJECT="${1:?Usage: revoke-kyc.sh <subject_address>}"
NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"
ADMIN_ADDR="${ADMIN_ADDR:-$(stellar keys address "$IDENTITY")}"

echo "==> Revoking KYC for $SUBJECT..."
stellar contract invoke \
  --id "$VITE_KYC_REGISTRY_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- revoke \
  --verifier "$ADMIN_ADDR" \
  --subject "$SUBJECT"

echo "Done."