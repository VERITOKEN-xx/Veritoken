#!/usr/bin/env bash
# Resume transfers on the compliance engine.
#
# Purpose:
#   Calls the compliance engine's `unpause` entry point so that transfers are
#   active again after a prior pause. This is an administrative action and
#   affects live contract state on the selected network.
#
# Usage:
#   bash scripts/admin/unpause.sh
#
# Network:
#   Taken from VITE_STELLAR_NETWORK (loaded from frontend/.env when present),
#   defaulting to "testnet". The contract ID is read from
#   VITE_COMPLIANCE_ENGINE_ID. Verify both before running against any network
#   that holds real value.
#
# Identity:
#   Taken from ADMIN_IDENTITY, defaulting to "alice". The identity must be the
#   compliance engine admin and must be configured in the local Stellar CLI
#   (e.g. via `stellar keys`). No key material is read or printed by this script.
#
# Dry-run / confirmation:
#   This script has NO dry-run mode and NO interactive confirmation prompt. It
#   invokes the contract immediately and cannot be undone by re-running it.
#   Confirm the target network and identity before executing.
#
# Expected output:
#   - "==> Unpausing compliance engine..." progress line
#   - Stellar CLI output for the `unpause` invocation (transaction result)
#   - "Done. Transfers are now active." on success
#   On failure, `set -euo pipefail` aborts the script with a non-zero exit code
#   and the CLI error output.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"

echo "==> Unpausing compliance engine..."
stellar contract invoke \
  --id "$VITE_COMPLIANCE_ENGINE_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- unpause

echo "Done. Transfers are now active."