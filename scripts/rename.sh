#!/usr/bin/env bash
# Rename the template into your app.
#
#   ./scripts/rename.sh <app_name> <bundle_id> "<Display Name>" [url_scheme]
#   ./scripts/rename.sh my_shop com.acme.my_shop "My Shop"
#
# What changes (old values are read from the project, so it can run again):
#   - Dart package name in pubspec.yaml and every import
#   - Android namespace, applicationId and the Kotlin package folder
#   - iOS bundle ids in the per-flavor xcconfig files (underscores become camelCase,
#     because iOS ids do not allow "_": my_shop -> myShop)
#   - display names, including the DEV- and UAT- flavor prefixes
#   - the custom URL scheme, if the project declares one (default: app_name without "_")
#
# Not renamed: Firebase projects, signing keys, store listings. See docs/ENVIRONMENT.md.
#
# Options: --skip-pub  do not run flutter pub get / gen-l10n afterwards

set -euo pipefail

cd "$(dirname "$0")/.."

SKIP_PUB=false
ARGS=()
for a in "$@"; do
  case "$a" in
    --skip-pub) SKIP_PUB=true ;;
    *) ARGS+=("$a") ;;
  esac
done

if [[ ${#ARGS[@]} -lt 3 ]]; then
  sed -n '2,/^# Options/p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
fi

NEW_PKG="${ARGS[0]}"
NEW_ID="${ARGS[1]}"
NEW_DISPLAY="${ARGS[2]}"
NEW_SCHEME="${ARGS[3]:-${NEW_PKG//_/}}"

[[ "$NEW_PKG" =~ ^[a-z][a-z0-9_]*$ ]] || { echo "app_name must be snake_case (a-z, 0-9, _)."; exit 1; }
[[ "$NEW_ID" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]] || { echo "bundle_id must look like com.company.app"; exit 1; }
[[ "$NEW_SCHEME" =~ ^[a-z][a-z0-9+.-]*$ ]] || { echo "url_scheme must be lowercase letters, digits, + . -"; exit 1; }

# iOS id: snake_case segments -> camelCase
NEW_IOS_ID="$(printf '%s' "$NEW_ID" | perl -pe 's/_([a-z0-9])/\u$1/g')"

# Old values, read from the project
OLD_PKG="$(sed -n 's/^name: *//p' pubspec.yaml | head -1)"
OLD_ID="$(sed -n 's/.*applicationId *= *"\([^"]*\)".*/\1/p' android/app/build.gradle.kts | head -1)"
OLD_IOS_ID="$(sed -n 's/^PRODUCT_BUNDLE_IDENTIFIER *= *//p' ios/Flutter/Release-prod.xcconfig | head -1)"
OLD_DISPLAY="$(sed -n 's/^APP_DISPLAY_NAME *= *//p' ios/Flutter/Release-prod.xcconfig | head -1)"
OLD_SCHEME="$(sed -n 's/.*<string>\([a-z][a-z0-9+.-]*\)<\/string>.*/\1/p' <(grep -A2 CFBundleURLSchemes ios/Runner/Info.plist 2>/dev/null) | head -1)"
[[ -n "$OLD_SCHEME" ]] || OLD_SCHEME="${OLD_PKG//_/}"

for v in OLD_PKG OLD_ID OLD_IOS_ID OLD_DISPLAY; do
  [[ -n "${!v}" ]] || { echo "Could not read $v from the project."; exit 1; }
done

echo "Package  : $OLD_PKG -> $NEW_PKG"
echo "Android  : $OLD_ID -> $NEW_ID"
echo "iOS      : $OLD_IOS_ID -> $NEW_IOS_ID"
echo "Display  : $OLD_DISPLAY -> $NEW_DISPLAY"
echo "Scheme   : $OLD_SCHEME -> $NEW_SCHEME"

# Text files to edit: skip generated output, dependencies and this script.
FILES=()
while IFS= read -r f; do FILES+=("$f"); done < <(
  find . \
    \( -name build -o -name .dart_tool -o -name Pods -o -name .git -o -name .idea \
       -o -name ephemeral -o -name .gradle -o -name node_modules -o -name .symlinks \) -prune -o \
    -type f \
    ! -name pubspec.lock ! -name .flutter-plugins-dependencies ! -name Generated.xcconfig \
    ! -name flutter_export_environment.sh ! -name rename.sh ! -name '*.png' ! -name '*.jpg' \
    ! -name '*.ttf' ! -name '*.otf' ! -name '*.jar' ! -name '*.enc' \
    -print | xargs grep -Il . 2>/dev/null
)

replace() {
  local from="$1" to="$2"
  [[ "$from" == "$to" ]] && return 0
  OLD="$from" NEW="$to" perl -pi -e 'BEGIN { $o = $ENV{OLD}; $n = $ENV{NEW} } s/\Q$o\E/$n/g' "${FILES[@]}"
}

# Order matters: longest identifiers first.
replace "$OLD_ID" "$NEW_ID"
replace "$OLD_IOS_ID" "$NEW_IOS_ID"
replace "$OLD_DISPLAY" "$NEW_DISPLAY"
replace "$OLD_SCHEME" "$NEW_SCHEME"
replace "$OLD_PKG" "$NEW_PKG"

# Kotlin package folder
OLD_DIR="android/app/src/main/kotlin/$(printf '%s' "$OLD_ID" | tr . /)"
NEW_DIR="android/app/src/main/kotlin/$(printf '%s' "$NEW_ID" | tr . /)"
if [[ -d "$OLD_DIR" && "$OLD_DIR" != "$NEW_DIR" ]]; then
  mkdir -p "$NEW_DIR"
  mv "$OLD_DIR"/* "$NEW_DIR"/
  # remove now-empty old folders up to the kotlin root
  d="$OLD_DIR"
  while [[ "$d" != "android/app/src/main/kotlin" ]]; do
    rmdir "$d" 2>/dev/null || break
    d="$(dirname "$d")"
  done
fi

[[ -f "${OLD_PKG}.iml" ]] && mv "${OLD_PKG}.iml" "${NEW_PKG}.iml"

if ! $SKIP_PUB && command -v flutter >/dev/null; then
  flutter pub get
  flutter gen-l10n
fi

echo
echo "Done. Next:"
echo "  1. Create Firebase apps for the new ids and add the config files (docs/ENVIRONMENT.md)."
echo "  2. Replace the launcher icons and splash (flutter_native_splash.yaml)."
echo "  3. flutter analyze && make test"
