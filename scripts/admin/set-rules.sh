#!/usr/bin/env bash
# Purpose: replace the compliance rules stored on the compliance engine contract
#          by invoking `set_rules` with the six values supplied on the command line.
#
# Usage: bash scripts/admin/set-rules.sh <max_transfer_amount> <min_holding_period_secs> \
#          <max_holders> <require_same_jurisdiction> <paused> <allowlist_mode>
#
# Arguments (all required, positional):
#   max_transfer_amount         integer, 0 means no cap
#   min_holding_period_secs     integer, 0 means no minimum holding period
#   max_holders                 integer, 0 means no holder limit
#   require_same_jurisdiction   true | false
#   paused                      true | false
#   allowlist_mode              true | false
#
# Environment / configuration:
#   VITE_COMPLIANCE_ENGINE_ID   contract id to target (required; read from
#                               frontend/.env when that file exists, otherwise
#                               from the current shell environment)
#   VITE_STELLAR_NETWORK        network to submit to (default: testnet)
#   ADMIN_IDENTITY              source account / signing identity (default: alice)
#
# Network and identity:
#   The script submits a real transaction to the network selected by
#   VITE_STELLAR_NETWORK using the account named by ADMIN_IDENTITY. Make sure
#   that identity is funded on that network and is authorized to administer the
#   compliance engine before running it.
#
# Dry-run and confirmation:
#   There is no dry-run mode and no interactive confirmation prompt. Running the
#   script immediately submits the transaction. To preview the call, copy the
#   `stellar contract invoke` command below and run it manually.
#
# Warning:
#   `set_rules` replaces the entire rule set. Every field is overwritten with the
#   value you pass, including `paused`. Passing `false` for `paused` unpauses the
#   engine, and passing `0` for a limit removes that limit. Re-read the current
#   rules before changing a single field.
#
# Expected output:
#   "==> Setting compliance rules..." followed by the `stellar contract invoke`
#   output (transaction hash / result), then "Done." A non-zero exit status
#   means the invocation failed and the rules were not updated.
#
# Example (no limits, not paused, no allowlist):
#   bash scripts/admin/set-rules.sh 0 0 0 false false false
#
# Example (cap 1000 tokens, 7-day hold, 500 holders, same-jurisdiction only):
#   bash scripts/admin/set-rules.sh 1000 604800 500 true false false

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

MAX_TRANSFER="${1:?Usage: set-rules.sh <max_transfer> <min_holding_secs> <max_holders> <require_same_jurisdiction> <paused> <allowlist_mode>}"
MIN_HOLD="${2:?Missing min_holding_period_secs}"
MAX_HOLDERS="${3:?Missing max_holders}"
SAME_JURISDICTION="${4:?Missing require_same_jurisdiction (true/false)}"
PAUSED="${5:?Missing paused (true/false)}"
ALLOWLIST_MODE="${6:?Missing allowlist_mode (true/false)}"
NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"

echo "==> Setting compliance rules..."
stellar contract invoke \
  --id "$VITE_COMPLIANCE_ENGINE_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- set_rules \
  --rules "{\"max_transfer_amount\":$MAX_TRANSFER,\"min_holding_period\":$MIN_HOLD,\"max_holders\":$MAX_HOLDERS,\"require_same_jurisdiction\":$SAME_JURISDICTION,\"paused\":$PAUSED,\"allowlist_mode\":$ALLOWLIST_MODE}"

echo "Done."
