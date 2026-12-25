#!/usr/bin/env bash
# Pause all transfers on the compliance engine.
#
# Purpose:
#   Invokes the compliance engine contract's `pause` entry point, halting all
#   transfers. This is an emergency/operational action and takes effect
#   immediately on the target network.
#
# Usage:
#   bash scripts/admin/pause.sh
#
# Configuration (environment variables, optionally loaded from frontend/.env):
#   VITE_COMPLIANCE_ENGINE_ID  Required. Contract ID of the compliance engine.
#   VITE_STELLAR_NETWORK       Target Stellar network (default: testnet).
#   ADMIN_IDENTITY             Source account/identity used to sign (default: alice).
#
# Dry-run / confirmation:
#   This script has NO dry-run mode and NO interactive confirmation prompt.
#   Running it immediately submits the `pause` transaction to the configured
#   network. Verify VITE_STELLAR_NETWORK and VITE_COMPLIANCE_ENGINE_ID before
#   running, especially when targeting mainnet.
#
# Expected output:
#   - "==> Pausing compliance engine..." progress line
#   - `stellar contract invoke` output for the `pause` call
#   - "Done. All transfers are now halted." on success
#   The script exits non-zero (set -euo pipefail) if the invocation fails.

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