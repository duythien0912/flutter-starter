#!/bin/bash
# Run or build the app for one flavor.
#
#   ./scripts/build.sh <command> <flavor> [platform]
#
# Commands:  run | apk | debug-apk | appbundle | ipa
# Flavors:   dev | uat | prod
# Platform:  android | ios (only used by `run`: picks the first connected device of that
#            platform. Set DEVICE=<id> to choose a device yourself. With neither,
#            flutter picks the device.)
#
# Every call passes --flavor <f> --dart-define-from-file=.env.<f>.
# iOS builds must run under bash (zsh breaks the define arguments).

set -euo pipefail

cd "$(dirname "$0")/.."

COMMAND="${1:-run}"
FLAVOR_IN="${2:-dev}"
PLATFORM="${3:-}"

case "$COMMAND" in
  run|apk|debug-apk|appbundle|ipa) ;;
  *)
    echo "Invalid command: $COMMAND"
    echo "Valid commands: run, apk, debug-apk, appbundle, ipa"
    exit 1
    ;;
esac

# shellcheck source=load_env.sh
source scripts/load_env.sh "$FLAVOR_IN"

echo "Flavor: $FLAVOR  Env file: $ENV_FILE"

# Native Firebase config is optional: the script skips it when nothing is committed.
./scripts/copy_configs.sh "$FLAVOR"

echo "Generating localizations..."
flutter gen-l10n
dart run scripts/generate_remote_localizations.dart

case "$COMMAND" in
  run)
    DEVICE_ARGS=()
    if [ -z "${DEVICE:-}" ] && [ -n "$PLATFORM" ]; then
      case "$PLATFORM" in
        android|ios) ;;
        *) echo "Invalid platform: $PLATFORM (use android or ios)"; exit 1 ;;
      esac
      DEVICE="$(flutter devices --machine 2>/dev/null | python3 -c '
import json, sys
want = sys.argv[1]
for d in json.load(sys.stdin):
    if d.get("targetPlatform", "").startswith(want):
        print(d["id"])
        break
' "$PLATFORM")"
      [ -n "$DEVICE" ] || { echo "No connected $PLATFORM device (flutter devices)."; exit 1; }
    fi
    [ -n "${DEVICE:-}" ] && DEVICE_ARGS=(-d "$DEVICE")
    echo "Running $FLAVOR on ${DEVICE:-the default device}..."
    flutter run --flavor "$FLAVOR" "$DART_DEFINE_ARGS" ${DEVICE_ARGS[@]+"${DEVICE_ARGS[@]}"}
    ;;
  apk)
    flutter build apk --release --flavor "$FLAVOR" "$DART_DEFINE_ARGS"
    echo "APK: build/app/outputs/flutter-apk/app-${FLAVOR}-release.apk"
    ;;
  debug-apk)
    flutter build apk --debug --flavor "$FLAVOR" "$DART_DEFINE_ARGS"
    echo "APK: build/app/outputs/flutter-apk/app-${FLAVOR}-debug.apk"
    ;;
  appbundle)
    flutter build appbundle --release --flavor "$FLAVOR" "$DART_DEFINE_ARGS"
    echo "AAB: build/app/outputs/bundle/${FLAVOR}Release/app-${FLAVOR}-release.aab"
    ;;
  ipa)
    flutter build ipa --release --flavor "$FLAVOR" "$DART_DEFINE_ARGS"
    echo "IPA: build/ios/ipa/"
    ;;
esac
