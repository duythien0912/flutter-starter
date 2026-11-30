#!/bin/bash
# Decrypt the native Firebase config files for a flavor.
#
#   ./scripts/copy_configs.sh <dev|uat|prod>
#
# Reads    config/<flavor>/GoogleService-Info.plist.enc  -> ios/Runner/GoogleService-Info.plist
#          config/<flavor>/google-services.json.enc      -> android/app/google-services.json
#
# The decryption secret comes from, in order:
#   1. the CONFIG_SECRET environment variable
#   2. a .config.secret file in the project root (gitignored)
#
# The destination files are deleted first, so a previous flavor's config never stays
# behind. When a flavor's config cannot be produced (no .enc files, no secret, missing
# or undecryptable file) the script prints a warning and exits 0 for dev (a template
# without Firebase still builds) and exits 1 for uat and prod. See docs/ENVIRONMENT.md.

set -uo pipefail

cd "$(dirname "$0")/.."

FLAVOR="${1:-}"
case "$FLAVOR" in
  dev|uat|prod) ;;
  *) echo "Usage: $0 <dev|uat|prod>"; exit 1 ;;
esac

SRC="config/$FLAVOR"

rm -f ios/Runner/GoogleService-Info.plist android/app/google-services.json

# dev may run without Firebase; uat and prod must not ship without it.
give_up() {
  echo "WARNING: $1"
  if [[ "$FLAVOR" == "dev" ]]; then
    echo "  Continuing without Firebase config for dev."
    exit 0
  fi
  echo "ERROR: Firebase config is required for '$FLAVOR'."
  exit 1
}

if ! ls "$SRC"/*.enc >/dev/null 2>&1; then
  give_up "no encrypted configs in $SRC."
fi

if [[ -n "${CONFIG_SECRET:-}" ]]; then
  SECRET="$CONFIG_SECRET"
elif [[ -f ".config.secret" ]]; then
  SECRET="$(cat .config.secret)"
else
  give_up "$SRC has encrypted files but no secret was found. Set CONFIG_SECRET or create .config.secret (see docs/ENVIRONMENT.md)."
fi

SKIPPED=0

decrypt_and_copy() {
  local name="$1" dst="$2" enc="$SRC/$1.enc"

  if [[ ! -f "$enc" ]]; then
    echo "WARNING: missing $enc (skipping)"
    SKIPPED=$((SKIPPED + 1))
    return
  fi

  if ! openssl enc -aes-256-cbc -pbkdf2 -d -in "$enc" -out "$dst" -pass pass:"$SECRET" 2>/dev/null; then
    rm -f "$dst"
    echo "WARNING: could not decrypt $enc, wrong secret? (skipping)"
    SKIPPED=$((SKIPPED + 1))
    return
  fi

  echo "Decrypted $enc -> $dst"
}

decrypt_and_copy "GoogleService-Info.plist" "ios/Runner/GoogleService-Info.plist"
decrypt_and_copy "google-services.json" "android/app/google-services.json"

[[ $SKIPPED -gt 0 ]] && give_up "$SKIPPED file(s) skipped for '$FLAVOR'."
echo "Config copy for '$FLAVOR' done."
exit 0
