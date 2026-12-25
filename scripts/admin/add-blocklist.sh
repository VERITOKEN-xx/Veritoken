#!/usr/bin/env bash
# Add an address to the compliance engine transfer blocklist.
#
# Purpose:
#   Invokes the compliance engine's `add_to_blocklist` entry point to block
#   transfers involving the given address. This is an admin-only operation.
#
# Usage:
#   bash scripts/admin/add-blocklist.sh <address>
#
# Arguments:
#   <address>   Stellar address to add to the blocklist (required).
#
# Environment:
#   VITE_COMPLIANCE_ENGINE_ID   Compliance engine contract ID (required; loaded
#                               from frontend/.env when present).
#   VITE_STELLAR_NETWORK        Stellar network to target (default: testnet).
#   ADMIN_IDENTITY              Source account/identity used to sign the
#                               invocation (default: alice).
#
# Behavior notes:
#   - No dry-run mode is implemented; the contract invocation is submitted
#     immediately.
#   - No confirmation prompt is implemented; the command runs without asking
#     for confirmation.
#   - The network and identity are read from the environment variables above,
#     falling back to the defaults listed.
#
# Expected output:
#   Prints "==> Adding <address> to blocklist...", the `stellar contract
#   invoke` output for the `add_to_blocklist` call, and finally "Done.".
#
# Example:
#   bash scripts/admin/add-blocklist.sh GA...

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

ADDR="${1:?Usage: add-blocklist.sh <address>}"
NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"

echo "==> Adding $ADDR to blocklist..."
stellar contract invoke \
  --id "$VITE_COMPLIANCE_ENGINE_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- add_to_blocklist \
  --addr "$ADDR"

echo "Done."