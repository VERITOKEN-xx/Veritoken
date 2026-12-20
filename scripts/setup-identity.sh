#!/usr/bin/env bash
# Create a testnet identity and fund it via Friendbot
# Usage: bash scripts/setup-identity.sh [name]
#
# Rerun behavior:
#   - Identity generation is safe to repeat: if the key already exists,
#     `stellar keys generate` fails and the script reuses the existing key.
#   - Friendbot funding is only meaningful for unfunded testnet accounts.
#     On rerun (or for an already-funded account) the request may fail or
#     be a no-op; errors are ignored and the script still exits successfully.
#   - This script always targets the Stellar testnet; it never touches mainnet.

set -euo pipefail

NAME="${1:-veritoken-dev}"
NETWORK="testnet"

echo "==> Generating identity: $NAME"
stellar keys generate --network $NETWORK $NAME || echo "    (already exists)"

ADDR=$(stellar keys address $NAME)
echo "    Address: $ADDR"

echo "==> Funding via Friendbot..."
curl -s "https://friendbot.stellar.org?addr=$ADDR" | python3 -m json.tool | grep -E '"hash"|"status"' || true

echo ""
echo "Done! Use '$NAME' as your identity in deploy.sh"