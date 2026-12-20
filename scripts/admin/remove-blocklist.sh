#!/usr/bin/env bash
# Remove an address from the compliance engine transfer blocklist.
#
# Purpose:
#   Invokes the compliance engine's `remove_from_blocklist` entry point to
#   allow transfers involving the given address again. This is an
#   administrative, state-changing operation.
#
# Usage:
#   bash scripts/admin/remove-blocklist.sh <address>
#
# Arguments:
#   <address>   Stellar address to remove from the blocklist (required).
#
# Environment:
#   VITE_COMPLIANCE_ENGINE_ID   Compliance engine contract ID (required;
#                               loaded from frontend/.env when present).
#   VITE_STELLAR_NETWORK        Target Stellar network (default: testnet).
#   ADMIN_IDENTITY              Stellar CLI source account/identity used to
#                               sign the transaction (default: alice).
#
# Network:
#   The contract invocation targets the network selected by
#   VITE_STELLAR_NETWORK (defaults to testnet). Ensure the configured
#   identity is funded and authorized on that network.
#
# Identity:
#   The transaction is signed by ADMIN_IDENTITY (default: alice). The
#   identity must hold the admin role required by the compliance engine.
#
# Dry-run / confirmation:
#   This script has NO dry-run mode and NO interactive confirmation prompt.
#   Running it submits a real transaction immediately. Verify the address,
#   network, and identity before invoking it.
#
# Output:
#   Prints a progress line ("==> Removing <address> from blocklist..."),
#   the `stellar contract invoke` output, and a final "Done." line on
#   success. On failure, `set -euo pipefail` causes a non-zero exit.
#
# Example:
#   bash scripts/admin/remove-blocklist.sh GA...

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

ADDR="${1:?Usage: remove-blocklist.sh <address>}"
NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"

echo "==> Removing $ADDR from blocklist..."
stellar contract invoke \
  --id "$VITE_COMPLIANCE_ENGINE_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- remove_from_blocklist \
  --addr "$ADDR"

echo "Done."