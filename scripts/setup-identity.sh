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

verify_identity() {
  local name="$1"
  local failures=0

  echo "==> Verifying deployment identity: $name"
  echo ""

  echo "[1/4] Account identity confirmation"
  if ADDR=$(stellar keys address "$name" 2>/dev/null); then
    echo "    PASS: address resolves to $ADDR"
    echo "          Confirm this matches your deployment notes / contract admin."
  else
    echo "    FAIL: could not resolve address for '$name'."
    echo "          Run: stellar keys generate --network $NETWORK $name"
    failures=$((failures + 1))
  fi
  echo ""

  echo "[2/4] Signer configuration"
  if stellar keys show "$name" >/dev/null 2>&1; then
    echo "    PASS: key entry '$name' is present in the local keystore."
  else
    echo "    FAIL: key entry '$name' not found (stellar keys show $name)."
    failures=$((failures + 1))
  fi
  if stellar network ls 2>/dev/null | grep -qx "$NETWORK"; then
    echo "    PASS: network '$NETWORK' is configured."
  else
    echo "    WARN: network '$NETWORK' not listed by 'stellar network ls'."
    echo "          Confirm the network name before deploying."
  fi
  echo "    Review: 'stellar keys ls' to confirm no stale identities are selected."
  echo ""

  echo "[3/4] Backup location expectations"
  echo "    MANUAL: confirm the keystore file for '$name' is backed up to an"
  echo "            encrypted, access-controlled location outside this repo."
  echo "            Typical local path: ~/.config/stellar/identity/$name.toml"
  echo "            Never commit the keystore file, secret key, or seed phrase."
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    if git status --porcelain 2>/dev/null | grep -Eiq '(identity|\.toml$|secret|seed)'; then
      echo "    WARN: git status shows files that may contain key material."
      echo "          Review before committing or pushing."
    else
      echo "    PASS: no obvious key-material files in git status."
    fi
  else
    echo "    SKIP: not inside a git work tree; check for key material manually."
  fi
  echo ""

  echo "[4/4] Secret-access policy"
  echo "    MANUAL: confirm read access is limited to required operators"
  echo "            (e.g. chmod 600 on the keystore file), and that rotation"
  echo "            and revocation steps are agreed and documented."
  echo ""

  if [ "$failures" -eq 0 ]; then
    echo "==> Verification checks passed (manual items still require review)."
    return 0
  else
    echo "==> Verification failed with $failures blocking issue(s)."
    return 1
  fi
}

if [ "$NAME" = "--verify" ]; then
  VERIFY_NAME="${2:-veritoken-dev}"
  verify_identity "$VERIFY_NAME"
  exit $?
fi

echo "==> Generating identity: $NAME"
stellar keys generate --network $NETWORK $NAME || echo "    (already exists)"

ADDR=$(stellar keys address $NAME)
echo "    Address: $ADDR"

echo "==> Funding via Friendbot..."
curl -s "https://friendbot.stellar.org?addr=$ADDR" | python3 -m json.tool | grep -E '"hash"|"status"' || true

echo ""
echo "Done! Use '$NAME' as your identity in deploy.sh"
