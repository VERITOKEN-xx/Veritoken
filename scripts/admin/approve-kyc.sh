#!/usr/bin/env bash
# Approve KYC for a subject address.
#
# Purpose:
#   Calls the KYC registry contract's `approve` entry point to record a KYC
#   approval for a subject address at the given tier, expiry, and jurisdiction.
#   This is a state-changing admin operation.
#
# Usage:
#   bash scripts/admin/approve-kyc.sh <subject_address> <tier> <expiry_timestamp> <jurisdiction>
#
# Arguments:
#   subject_address    Stellar address of the subject being approved (e.g. GA...)
#   tier               KYC tier to grant (e.g. 1)
#   expiry_timestamp   Unix timestamp in seconds when the approval expires
#                      (use 0 for no expiry)
#   jurisdiction       Jurisdiction code for the approval (e.g. US)
#
# Environment:
#   VITE_STELLAR_NETWORK   Target Stellar network (default: testnet)
#   ADMIN_IDENTITY         Stellar CLI key identity used to sign (default: alice)
#   ADMIN_ADDR             Verifier address; defaults to the address of
#                          ADMIN_IDENTITY resolved via `stellar keys address`
#   VITE_KYC_REGISTRY_ID   KYC registry contract ID (required; no default)
#   frontend/.env          If present, sourced automatically to populate the
#                          variables above.
#
# Network:
#   The invocation targets the network in VITE_STELLAR_NETWORK (default:
#   testnet). Confirm this value before running against any non-test network.
#
# Dry-run / confirmation:
#   This script has NO dry-run mode and NO interactive confirmation prompt.
#   Running it submits a real transaction immediately. Verify the arguments
#   and network first.
#
# Output:
#   Prints a progress line describing the approval, then the `stellar contract
#   invoke` output (including the transaction result), and finally "Done.".
#   On failure, `set -euo pipefail` aborts the script with a non-zero exit code.
#
# Example:
#   bash scripts/admin/approve-kyc.sh GA... 1 1735689600 US

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../../frontend/.env"
if [[ -f "$ENV_FILE" ]]; then
  set -a; source "$ENV_FILE"; set +a
fi

SUBJECT="${1:?Usage: approve-kyc.sh <subject_address> <tier> <expiry_timestamp> <jurisdiction>}"
TIER="${2:?Missing tier (e.g. 1)}"
EXPIRY="${3:?Missing expiry timestamp (unix seconds; 0 = no expiry)}"
JURISDICTION="${4:?Missing jurisdiction (e.g. US)}"
NETWORK="${VITE_STELLAR_NETWORK:-testnet}"
IDENTITY="${ADMIN_IDENTITY:-alice}"
ADMIN_ADDR="${ADMIN_ADDR:-$(stellar keys address "$IDENTITY")}"

echo "==> Approving KYC for $SUBJECT (tier=$TIER expiry=$EXPIRY jurisdiction=$JURISDICTION)..."
stellar contract invoke \
  --id "$VITE_KYC_REGISTRY_ID" \
  --network "$NETWORK" \
  --source-account "$IDENTITY" \
  -- approve \
  --verifier "$ADMIN_ADDR" \
  --subject "$SUBJECT" \
  --tier "$TIER" \
  --expiry "$EXPIRY" \
  --jurisdiction "$JURISDICTION"

echo "Done."