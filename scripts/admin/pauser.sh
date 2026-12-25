#!/usr/bin/env bash
# Pause all transfers on the compliance engine.
#
# Purpose:
#   Invokes the compliance engine's `pause` entry point, halting all transfers.
#   NOTE: This script currently duplicates the behavior of scripts/admin/pause.sh.
#   Prefer pause.sh; this file is retained for compatibility and should be kept
#   in sync with it until one is removed.
#
# Usage:
#   bash scripts/admin/pauser.sh
#
# Environment:
#   Loads variables from frontend/.env when that file exists.
#   VITE_COMPLIANCE_ENGINE_ID  Contract ID of the compliance engine (required).
#   VITE_STELLAR_NETWORK       Stellar network to target (default: testnet).
#   ADMIN_IDENTITY             Source account/identity used to sign (default: alice).
#
# Network:
#   Targets the network given by VITE_STELLAR_NETWORK (default: testnet).
#   No network-dependent behavior is verified by this script itself.
#
# Dry-run / confirmation:
#   This script has NO dry-run mode and NO confirmation prompt. Running it
#   immediately submits a transaction that pauses the compliance engine.
#
# Expected output:
#   Prints "==> Pausing compliance engine..." before invoking the contract,
#   then "Done. All transfers are now halted." after the invocation succeeds.
#   Exits non-zero (set -euo pipefail) if the contract invocation fails.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"

echo "==> Pausing compliance engine..."
stellar contract invoke \
  --id "$VITE_COMPLIANCE_ENGINE_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- pause

echo "Done. All transfers are now halted."