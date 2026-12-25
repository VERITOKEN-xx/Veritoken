#!/usr/bin/env bash
# Add a KYC verifier address to the KYC registry.
#
# Purpose:
#   Grants an address permission to act as a KYC verifier in the KYC registry
#   contract (add_verifier). The caller must be the registry admin.
#
# Usage:
#   bash scripts/admin/add-verifier.sh <verifier_address>
#
# Arguments:
#   <verifier_address>  Stellar address to grant verifier status (required).
#
# Environment:
#   VITE_KYC_REGISTRY_ID  KYC registry contract ID (required; loaded from
#                         frontend/.env when present).
#   VITE_STELLAR_NETWORK  Stellar network to target (default: testnet).
#   ADMIN_IDENTITY        Stellar CLI identity used to sign (default: alice).
#   ADMIN_ADDR            Admin address passed as --caller; defaults to the
#                         address of ADMIN_IDENTITY resolved via
#                         `stellar keys address`.
#
# Network:
#   Targets the network in VITE_STELLAR_NETWORK (default: testnet). This is a
#   live contract invocation on that network, not a local simulation.
#
# Dry-run and confirmation:
#   This script has no dry-run mode and no interactive confirmation prompt.
#   It submits the transaction immediately when run. Verify the network,
#   contract ID, identity, and verifier address before executing.
#
# Expected output:
#   Prints a progress line ("==> Adding verifier ..."), the `stellar contract
#   invoke` output for the add_verifier call, and a final "Done." line.
#
# Example:
#   bash scripts/admin/add-verifier.sh GBXXXXXX...

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

VERIFIER="${1:?Usage: add-verifier.sh <verifier_address>}"
NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"
ADMIN_ADDR="${ADMIN_ADDR:-$(stellar keys address "$IDENTITY")}"

echo "==> Adding verifier $VERIFIER to KYC registry..."
stellar contract invoke \
  --id "$VITE_KYC_REGISTRY_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- add_verifier \
  --caller "$ADMIN_ADDR" \
  --verifier "$VERIFIER"

echo "Done."