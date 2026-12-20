#!/usr/bin/env bash
# Create a testnet identity and fund it via Friendbot
# Usage: bash scripts/setup-identity.sh [name]
#
# Deployment identity backup verification
# ---------------------------------------
# Before deploying with an identity created by this script, confirm the
# following. Run `bash scripts/setup-identity.sh --verify [name]` for a
# small, non-destructive check of the local identity state.
#
# 1. Account identity confirmation
#    - `stellar keys address <name>` must print the public address you expect
#      to deploy from. Compare it with the address recorded in your deployment
#      notes or the contract admin entry.
#    - The address is public and safe to share; the secret key is not.
#
# 2. Signer configuration
#    - `stellar keys show <name>` lists the key entry and its network binding.
#    - `stellar keys ls` lists all configured identities; confirm the intended
#      name is present and no stale test identities are selected by mistake.
#    - `stellar network ls` confirms the network name used here (`testnet`)
#      matches the network you intend to deploy to.
#
# 3. Backup location expectations
#    - `stellar keys generate` stores the secret key in the local Stellar CLI
#      keystore (typically `~/.config/stellar/identity/<name>.toml`). That file
#      is the backup source; copy it to an encrypted, access-controlled store
#      (for example a password manager or encrypted volume).
#    - Never commit the keystore file, a secret key, or a seed phrase to this
#      repository. Keep backups outside the working tree and confirm
#      `git status` is clean of key material before pushing.
#    - Record only the public address and the backup location reference (not
#      the secret) in deployment notes.
#
# 4. Secret-access policy
#    - Limit read access to the keystore file and its backup to the operators
#      who need to deploy (for example `chmod 600` on the local file).
#    - Agree who may use the identity, and how it is rotated or revoked:
#      generate a replacement identity, update the contract admin/signer as
#      required, then remove the old key from the keystore and backups.
#    - If a key may have been exposed, treat it as compromised: rotate first,
#      then investigate. Do not reuse an exposed key.
#
# The verification mode below only reads local CLI state and prints guidance;
# it does not create, fund, modify, or delete any identity.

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
echo "Before deploying, run: bash scripts/setup-identity.sh --verify $NAME"