#!/usr/bin/env bash
# Build a flavor, install it on a device and run the Maestro flows in .maestro/.
#
#   ./scripts/e2e.sh                        whole suite, android, dev
#   ./scripts/e2e.sh .maestro/auth          one folder
#   ./scripts/e2e.sh .maestro/auth/login.yaml   one flow
#   ./scripts/e2e.sh --platform ios --flavor uat
#   ./scripts/e2e.sh --no-build             reuse the app already installed
#
# Flows:       every .yaml under .maestro/ except folders named shared/ or subflows/
#              (those hold files pulled in with runFlow:).
# Parameters:  every KEY=VALUE in .env.e2e.example, then .env.e2e on top, is passed
#              as -e KEY=VALUE. APP_ID is derived per platform: Android from
#              android/app/build.gradle.kts, iOS from ios/Flutter/Debug-<flavor>.xcconfig.
# Output:      build/e2e-report/ (report.html, run.log), build/e2e-output/ (screenshots).
#
# See docs/E2E.md.

set -euo pipefail

SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
cd "$(dirname "$0")/.."

PLATFORM="android"
FLAVOR_IN="dev"
BUILD=true
TARGET=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --platform) PLATFORM="$2"; shift 2 ;;
    --flavor|--env) FLAVOR_IN="$2"; shift 2 ;;
    --no-build) BUILD=false; shift ;;
    -h|--help) sed -n '2,/^# See docs/p' "$SELF" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) TARGET="$1"; shift ;;
  esac
done

[[ "$PLATFORM" == "android" || "$PLATFORM" == "ios" ]] || { echo "Invalid --platform: $PLATFORM"; exit 1; }
command -v maestro >/dev/null || { echo "maestro is not on PATH (https://maestro.dev)"; exit 1; }

# shellcheck source=load_env.sh
source scripts/load_env.sh "$FLAVOR_IN"

# APP_ID per platform
if [[ "$PLATFORM" == "android" ]]; then
  # applicationId + the flavor's applicationIdSuffix
  GRADLE="android/app/build.gradle.kts"
  BASE_ID="$(sed -n 's/.*applicationId *= *"\([^"]*\)".*/\1/p' "$GRADLE" | head -1)"
  [[ -n "$BASE_ID" ]] || { echo "Could not read applicationId from $GRADLE"; exit 1; }
  SUFFIX="$(awk -v f="$FLAVOR" '
    $0 ~ "create\\(\"" f "\"\\)" { inblock=1 }
    inblock && /applicationIdSuffix/ { match($0, /"[^"]*"/); print substr($0, RSTART+1, RLENGTH-2); exit }
    inblock && /^ *}/ { exit }
  ' "$GRADLE")"
  APP_ID="${BASE_ID}${SUFFIX}"
else
  # PRODUCT_BUNDLE_IDENTIFIER from the Debug-<flavor> xcconfig (the e2e build is a debug build)
  XCCONFIG="ios/Flutter/Debug-${FLAVOR}.xcconfig"
  [[ -f "$XCCONFIG" ]] || { echo "Missing $XCCONFIG"; exit 1; }
  APP_ID="$(sed -n 's/^ *PRODUCT_BUNDLE_IDENTIFIER *= *\(.*[^ ]\) *$/\1/p' "$XCCONFIG" | head -1)"
  [[ -n "$APP_ID" ]] || { echo "Could not read PRODUCT_BUNDLE_IDENTIFIER from $XCCONFIG"; exit 1; }
fi

# Flows to run
if [[ -n "$TARGET" ]]; then
  [[ -e "$TARGET" ]] || { echo "No such flow or folder: $TARGET"; exit 1; }
  FLOWS=("$TARGET")
else
  [[ -d .maestro ]] || { echo "No .maestro/ folder: nothing to run."; exit 1; }
  FLOWS=()
  while IFS= read -r f; do FLOWS+=("$f"); done < <(
    find .maestro -name '*.yaml' -not -path '*/shared/*' -not -path '*/subflows/*' | sort)
  [[ ${#FLOWS[@]} -gt 0 ]] || { echo "No flows found in .maestro/"; exit 1; }
fi

# Parameters
PARAMS=()
for f in .env.e2e.example .env.e2e; do
  [[ -f "$f" ]] || continue
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
    [[ "$line" =~ ^([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]] || continue
    [[ "${BASH_REMATCH[1]}" == "APP_ID" ]] && continue
    [[ -n "${BASH_REMATCH[2]}" ]] && PARAMS+=("-e" "${BASH_REMATCH[1]}=${BASH_REMATCH[2]}")
  done < "$f"
done

# Device
if [[ "$PLATFORM" == "android" ]]; then
  DEVICE="$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')"
  [[ -n "$DEVICE" ]] || { echo "No Android device attached (adb devices)."; exit 1; }
else
  DEVICE="$(xcrun simctl list devices booted | sed -n 's/.*(\([0-9A-Fa-f-]\{36\}\)) (Booted).*/\1/p' | head -1)"
  [[ -n "$DEVICE" ]] || { echo "No booted iOS simulator."; exit 1; }
fi

if $BUILD; then
  ./scripts/copy_configs.sh "$FLAVOR"
  flutter gen-l10n
  dart run scripts/generate_remote_localizations.dart
  if [[ "$PLATFORM" == "android" ]]; then
    flutter build apk --debug --flavor "$FLAVOR" "$DART_DEFINE_ARGS"
    adb -s "$DEVICE" install -r "build/app/outputs/flutter-apk/app-${FLAVOR}-debug.apk"
  else
    flutter build ios --simulator --debug --flavor "$FLAVOR" "$DART_DEFINE_ARGS"
    xcrun simctl install "$DEVICE" build/ios/iphonesimulator/Runner.app
  fi
fi

REPORT_DIR="build/e2e-report"
OUTPUT_DIR="build/e2e-output"
mkdir -p "$REPORT_DIR" "$OUTPUT_DIR"

echo "platform=$PLATFORM device=$DEVICE flavor=$FLAVOR appId=$APP_ID flows=${#FLOWS[@]}"

set +e
maestro --device "$DEVICE" test \
  -e "APP_ID=$APP_ID" \
  ${PARAMS[@]+"${PARAMS[@]}"} \
  --test-suite-name "${FLAVOR}-${PLATFORM}" \
  --test-output-dir "$OUTPUT_DIR" \
  --format html --output "$REPORT_DIR/report.html" \
  "${FLOWS[@]}" 2>&1 | tee "$REPORT_DIR/run.log"
STATUS=${PIPESTATUS[0]}
set -e

echo "Report: $REPORT_DIR/report.html"
exit "$STATUS"
