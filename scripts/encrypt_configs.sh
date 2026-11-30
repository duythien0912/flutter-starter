#!/bin/bash
# Encrypt the plaintext native configs in config/<flavor>/ into .enc files.
#
#   ./scripts/encrypt_configs.sh <dev|uat|prod>
#
# Put the real files from Firebase in config/<flavor>/ first:
#   GoogleService-Info.plist, google-services.json
# Plaintext files are gitignored; commit only the .enc files.
#
# The secret comes from CONFIG_SECRET or .config.secret (same as copy_configs.sh).

set -euo pipefail

cd "$(dirname "$0")/.."

FLAVOR="${1:-}"
case "$FLAVOR" in
  dev|uat|prod) ;;
  *) echo "Usage: $0 <dev|uat|prod>"; exit 1 ;;
esac

if [[ -n "${CONFIG_SECRET:-}" ]]; then
  SECRET="$CONFIG_SECRET"
elif [[ -f ".config.secret" ]]; then
  SECRET="$(cat .config.secret)"
else
  echo "ERROR: no secret. Set CONFIG_SECRET or create .config.secret (see docs/ENVIRONMENT.md)."
  exit 1
fi

SRC="config/$FLAVOR"
COUNT=0

encrypt_file() {
  local name="$1" src="$SRC/$1"

  if [[ ! -f "$src" ]]; then
    echo "SKIP: $src not found"
    return
  fi

  openssl enc -aes-256-cbc -pbkdf2 -in "$src" -out "$src.enc" -pass pass:"$SECRET"
  echo "Encrypted $src -> $src.enc"
  COUNT=$((COUNT + 1))
}

encrypt_file "GoogleService-Info.plist"
encrypt_file "google-services.json"

echo "$COUNT file(s) encrypted for '$FLAVOR'. Commit the .enc files only."
