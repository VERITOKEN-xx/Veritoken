#!/usr/bin/env bash
# Check the KYC status of an address.
#
# Usage:
#   bash scripts/admin/check-kyc.sh <address>
#
# Example:
#   bash scripts/admin/check-kyc.sh GA...
#
# Behavior:
#   - Read-only query: calls the KYC registry's `get_record` entry point and
#     prints the stored KYC record for the given address. It does not submit a
#     transaction or modify on-chain state.
#   - Network: taken from VITE_STELLAR_NETWORK (default: testnet).
#   - Identity: the source account is taken from ADMIN_IDENTITY (default: alice).
#     It is only used to sign the read-only simulation/invocation request.
#   - Dry-run / confirmation: not applicable. This script performs no state
#     changes, so it has no --dry-run flag and does not prompt for confirmation.
#   - Output: prints a "==> KYC record for <address>:" header followed by the
#     `stellar contract invoke` output for `get_record` (the record fields for
#     the address, or an error if the address has no record).
#
# Environment:
#   Loads variables from frontend/.env when that file exists.
#   Requires VITE_KYC_REGISTRY_ID to be set (the KYC registry contract ID).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

ADDR="${1:?Usage: check-kyc.sh <address>}"
NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"

echo "==> KYC record for $ADDR:"
stellar contract invoke \
  --id "$VITE_KYC_REGISTRY_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- get_record \
  --addr "$ADDR"