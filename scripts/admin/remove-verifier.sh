#!/usr/bin/env bash
# Remove a KYC verifier address from the KYC registry.
#
# Purpose:
#   Removes an existing verifier from the KYC registry so it can no longer
#   approve, reject, or revoke KYC records. Removal does NOT revoke approvals
#   the verifier already issued; those remain active until explicitly revoked.
#   See docs/verifier-key-revocation.md before removing a verifier.
#
# Usage:
#   bash scripts/admin/remove-verifier.sh <verifier_address>
#
# Arguments:
#   <verifier_address>  Stellar address of the verifier to remove (required).
#
# Network:
#   Uses VITE_STELLAR_NETWORK from frontend/.env if present, otherwise
#   defaults to "testnet". The contract ID is read from VITE_KYC_REGISTRY_ID.
#
# Identity:
#   Signs with the Stellar CLI identity named by ADMIN_IDENTITY (default:
#   "alice"). The caller address is ADMIN_ADDR if set, otherwise the address
#   resolved from that identity via `stellar keys address`.
#
# Dry-run / confirmation:
#   This script has NO dry-run mode and NO interactive confirmation prompt.
#   Running it submits the remove_verifier transaction immediately. Verify the
#   verifier address, network, and identity before executing.
#
# Expected output:
#   Prints a progress line, the `stellar contract invoke` result for
#   remove_verifier, and a closing reminder that existing approvals by the
#   removed verifier remain active until revoked.
#
# Example:
#   bash scripts/admin/remove-verifier.sh GBXXXXXX...

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

VERIFIER="${1:?Usage: remove-verifier.sh <verifier_address>}"
NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"
ADMIN_ADDR="${ADMIN_ADDR:-$(stellar keys address "$IDENTITY")}"

echo "==> Removing verifier $VERIFIER from KYC registry..."
stellar contract invoke \
  --id "$VITE_KYC_REGISTRY_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- remove_verifier \
  --caller "$ADMIN_ADDR" \
  --verifier "$VERIFIER"

echo "Done. Existing approvals by $VERIFIER remain active until revoked."