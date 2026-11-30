#!/usr/bin/env bash
# Build and distribute UAT or production artifacts.
#
#   ./scripts/deploy.sh                 interactive menu
#   ./scripts/deploy.sh <uat|prod> <android-apk|android-aab|ios>
#
# Distribution targets are placeholders: fill them in .env.deploy (gitignored,
# template in .env.deploy.example) or export them in your shell.
#
#   FIREBASE_APP_ID     Firebase Android app id (1:xxx:android:yyy)   [UAT APK upload]
#   FIREBASE_TOKEN      firebase login:ci token, or set GOOGLE_APPLICATION_CREDENTIALS
#   FIREBASE_TESTERS    optional, comma-separated e-mails
#   FIREBASE_GROUPS     optional, comma-separated groups
#   PRODUCT_LAUNCH_YEAR optional, used for the UAT build number (default: this year)
#
# Environment toggles:
#   SHOREBIRD_MODE=release|patch   wrap the build with Shorebird (see docs/RELEASE.md)
#   SHOREBIRD_PATCH_VERSION=1.2.3+45  release to patch (required for patch)
#   RELEASE_NOTES="text"           skips the notes prompt
#
# Store uploads (Play Console, TestFlight, App Store) stay manual: the script
# prints where the artifact is and the next step.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

PUBSPEC="$PROJECT_ROOT/pubspec.yaml"
LOG_DIR="$PROJECT_ROOT/build/deploy_logs"
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/deploy_$(date +%Y%m%d_%H%M%S).log"

C_RESET='\033[0m'; C_BOLD='\033[1m'; C_RED='\033[0;31m'; C_GREEN='\033[0;32m'
C_YELLOW='\033[1;33m'; C_CYAN='\033[0;36m'

info()    { echo -e "${C_CYAN}-- $1${C_RESET}"; }
success() { echo -e "${C_GREEN}${C_BOLD}OK  $1${C_RESET}"; }
warn()    { echo -e "${C_YELLOW}WARN  $1${C_RESET}"; }
error()   { echo -e "${C_RED}${C_BOLD}ERROR  $1${C_RESET}"; }

DEPLOY_ENV=""        # uat | prod
TARGET=""            # android-apk | android-aab | ios
VERSION_NAME=""
BUILD_NUMBER=""
ORIGINAL_VERSION_LINE=""
SHOREBIRD_MODE="${SHOREBIRD_MODE:-}"
SHOREBIRD_PATCH_VERSION="${SHOREBIRD_PATCH_VERSION:-}"
RELEASE_NOTES="${RELEASE_NOTES:-}"
UPLOAD_FIREBASE=false
APK_PATH=""
AAB_PATH=""
ARCHIVE_PATH=""

restore_pubspec_version() {
  if [[ -n "$ORIGINAL_VERSION_LINE" ]]; then
    local v="${ORIGINAL_VERSION_LINE#version: }"
    sed -i.bak "s/^version: .*/version: ${v}/" "$PUBSPEC" && rm -f "$PUBSPEC.bak"
    info "pubspec.yaml version restored to ${v}"
  fi
}
trap restore_pubspec_version EXIT

pick() {
  local prompt="$1" varname="$2"; shift 2
  local options=("$@") i key
  echo; echo -e "${C_BOLD}$prompt${C_RESET}"
  for i in "${!options[@]}"; do echo "  $((i + 1))) ${options[$i]}"; done
  while true; do
    read -rsn1 -p "Press a number: " key </dev/tty; echo "$key"
    if [[ "$key" =~ ^[0-9]$ ]] && (( key >= 1 && key <= ${#options[@]} )); then
      printf -v "$varname" '%d' "$((key - 1))"; return
    fi
  done
}

load_env_deploy() {
  local file="$PROJECT_ROOT/.env.deploy" line
  [[ -f "$file" ]] || return 0
  info "Loading .env.deploy"
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
    [[ "$line" =~ ^([A-Z_][A-Z0-9_]*)=(.*)$ ]] || continue
    local value="${BASH_REMATCH[2]}"
    value="${value%\"}"; value="${value#\"}"; value="${value%\'}"; value="${value#\'}"
    export "${BASH_REMATCH[1]}=$value"
  done < "$file"
}

select_target() {
  if [[ -n "${1:-}" && -n "${2:-}" ]]; then
    DEPLOY_ENV="$1"; TARGET="$2"
  else
    local labels=(
      "UAT  Android APK  -> Firebase App Distribution"
      "UAT  iOS archive  -> TestFlight via Transporter"
      "Prod Android APK  -> direct distribution"
      "Prod Android AAB  -> Google Play"
      "Prod iOS archive  -> App Store via Transporter"
    )
    local keys=("uat android-apk" "uat ios" "prod android-apk" "prod android-aab" "prod ios")
    local idx; pick "Select a deployment target" idx "${labels[@]}"
    read -r DEPLOY_ENV TARGET <<<"${keys[$idx]}"
  fi
  [[ "$DEPLOY_ENV" == "uat" || "$DEPLOY_ENV" == "prod" ]] || { error "Environment must be uat or prod"; exit 1; }
  case "$TARGET" in android-apk|android-aab|ios) ;; *) error "Unknown target: $TARGET"; exit 1 ;; esac
  # A Shorebird patch ships over the air: there is no build to hand out.
  [[ "$DEPLOY_ENV" == "uat" && "$TARGET" == "android-apk" && "$SHOREBIRD_MODE" != "patch" ]] && UPLOAD_FIREBASE=true
  return 0
}

select_version() {
  local current; current="$(grep -E '^version:' "$PUBSPEC" | awk '{print $2}' | cut -d'+' -f1)"

  if [[ "$SHOREBIRD_MODE" == "patch" ]]; then
    [[ "$SHOREBIRD_PATCH_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$ ]] || {
      error "SHOREBIRD_PATCH_VERSION must look like 1.2.3+45"; exit 1; }
    VERSION_NAME="${SHOREBIRD_PATCH_VERSION%%+*}"
    BUILD_NUMBER="${SHOREBIRD_PATCH_VERSION##*+}"
  else
    echo "Current version in pubspec.yaml: $current"
    while true; do
      read -rp "Version name (e.g. 1.2.0): " VERSION_NAME
      [[ "$VERSION_NAME" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && break
      warn "Use MAJOR.MINOR.PATCH"
    done
    if [[ "$DEPLOY_ENV" == "prod" ]]; then
      while true; do
        read -rp "Build number (integer): " BUILD_NUMBER
        [[ "$BUILD_NUMBER" =~ ^[0-9]+$ ]] && break
        warn "Build number must be a positive integer"
      done
    else
      local launch="${PRODUCT_LAUNCH_YEAR:-$(date +%Y)}"
      BUILD_NUMBER="$(( $(date +%Y) - launch + 1 ))$(date +%m%d%H%M)"
      info "UAT build number (auto): $BUILD_NUMBER"
    fi
  fi

  ORIGINAL_VERSION_LINE="$(grep -E '^version:' "$PUBSPEC" | head -1)"
  sed -i.bak "s/^version: .*/version: ${VERSION_NAME}+${BUILD_NUMBER}/" "$PUBSPEC" && rm -f "$PUBSPEC.bak"
}

collect_release_notes() {
  [[ -n "$RELEASE_NOTES" ]] && return 0
  echo "Release notes (finish with an empty line):"
  local line
  while IFS= read -r line; do
    [[ -z "$line" ]] && break
    RELEASE_NOTES+="$line"$'\n'
  done
  [[ -z "${RELEASE_NOTES// /}" ]] && RELEASE_NOTES="${DEPLOY_ENV} build ${VERSION_NAME}+${BUILD_NUMBER}"
  return 0
}

check_prereqs() {
  local missing=()
  command -v flutter >/dev/null || missing+=("flutter")
  $UPLOAD_FIREBASE && { command -v firebase >/dev/null || missing+=("firebase-tools (npm i -g firebase-tools)"); }
  [[ -n "$SHOREBIRD_MODE" ]] && { command -v shorebird >/dev/null || missing+=("shorebird"); }
  if [[ ${#missing[@]} -gt 0 ]]; then
    error "Missing tools: ${missing[*]}"; exit 1
  fi

  if $UPLOAD_FIREBASE; then
    [[ -n "${FIREBASE_APP_ID:-}" ]] || { error "FIREBASE_APP_ID is not set (see .env.deploy.example)"; exit 1; }
    if [[ -z "${FIREBASE_TOKEN:-}" && -z "${GOOGLE_APPLICATION_CREDENTIALS:-}" ]]; then
      error "Set FIREBASE_TOKEN or GOOGLE_APPLICATION_CREDENTIALS"; exit 1
    fi
  fi
  return 0
}

# Runs a flutter build, or the Shorebird equivalent when SHOREBIRD_MODE is set.
# $1 = platform (android|ios), rest = flutter build command for the plain case.
build() {
  local platform="$1"; shift
  local defines=(--build-name="$VERSION_NAME" --build-number="$BUILD_NUMBER" "$DART_DEFINE_ARGS")
  # Shorebird builds an AAB unless told otherwise.
  local artifact=()
  [[ "$TARGET" == "android-apk" ]] && artifact=(--artifact apk)
  case "$SHOREBIRD_MODE" in
    release) shorebird release "$platform" --flutter-version=system --flavor "$DEPLOY_ENV" ${artifact[@]+"${artifact[@]}"} -- "${defines[@]}" ;;
    patch)   shorebird patch "$platform" --release-version "$SHOREBIRD_PATCH_VERSION" --flavor "$DEPLOY_ENV" -- "${defines[@]}" ;;
    *)       "$@" --flavor "$DEPLOY_ENV" "${defines[@]}" ;;
  esac
}

build_target() {
  # shellcheck source=load_env.sh
  source "$SCRIPT_DIR/load_env.sh" "$DEPLOY_ENV"
  ./scripts/copy_configs.sh "$DEPLOY_ENV"
  flutter gen-l10n
  dart run scripts/generate_remote_localizations.dart

  local output
  case "$TARGET" in
    android-apk)
      APK_PATH="build/app/outputs/flutter-apk/app-${DEPLOY_ENV}-release.apk"; output="$APK_PATH"
      build android flutter build apk --release ;;
    android-aab)
      AAB_PATH="build/app/outputs/bundle/${DEPLOY_ENV}Release/app-${DEPLOY_ENV}-release.aab"; output="$AAB_PATH"
      build android flutter build appbundle --release ;;
    ios)
      ARCHIVE_PATH="build/ios/archive/Runner.xcarchive"; output="$ARCHIVE_PATH"
      build ios flutter build xcarchive --release ;;
  esac
  # A Shorebird patch ships over the air and leaves no build output.
  [[ "$SHOREBIRD_MODE" == "patch" ]] && { success "Shorebird patch published"; return 0; }
  [[ -e "$output" ]] || { error "Build output not found: $output"; exit 1; }
  success "Built: $output"
}

upload_firebase() {
  info "Uploading to Firebase App Distribution"
  local notes_file; notes_file="$(mktemp)"
  echo "$RELEASE_NOTES" > "$notes_file"
  local args=(appdistribution:distribute "$APK_PATH" --app "$FIREBASE_APP_ID" --release-notes-file "$notes_file")
  [[ -n "${FIREBASE_TESTERS:-}" ]] && args+=(--testers "$FIREBASE_TESTERS")
  [[ -n "${FIREBASE_GROUPS:-}" ]] && args+=(--groups "$FIREBASE_GROUPS")
  [[ -n "${FIREBASE_TOKEN:-}" ]] && args+=(--token "$FIREBASE_TOKEN")
  firebase "${args[@]}" || { rm -f "$notes_file"; error "Firebase upload failed"; exit 1; }
  rm -f "$notes_file"
  success "Uploaded to Firebase App Distribution"
}

print_summary() {
  echo
  success "Deploy complete: $DEPLOY_ENV $TARGET ${VERSION_NAME}+${BUILD_NUMBER}"
  case "$TARGET" in
    android-apk)
      $UPLOAD_FIREBASE || echo "Next: share $APK_PATH with testers." ;;
    android-aab)
      echo "Next: upload $AAB_PATH in Google Play Console." ;;
    ios)
      if [[ "$DEPLOY_ENV" == "prod" ]]; then
        echo "Next: open Transporter, select $ARCHIVE_PATH, submit to App Store."
      else
        echo "Next: open Transporter, select $ARCHIVE_PATH, submit to TestFlight."
      fi
      echo "Alt:  Xcode > Window > Organizer > Distribute App." ;;
  esac
  echo "Log: $LOG_FILE"
}

main() {
  load_env_deploy
  select_target "${1:-}" "${2:-}"
  select_version
  $UPLOAD_FIREBASE && collect_release_notes
  check_prereqs

  echo
  echo "Target:  $DEPLOY_ENV $TARGET"
  echo "Version: ${VERSION_NAME}+${BUILD_NUMBER}"
  [[ -n "$SHOREBIRD_MODE" ]] && echo "Shorebird: $SHOREBIRD_MODE ${SHOREBIRD_PATCH_VERSION}"
  read -rp "Proceed? [Y/n] " ans
  [[ "${ans:-y}" =~ ^[Yy] ]] || { warn "Cancelled"; exit 0; }

  exec > >(tee -a "$LOG_FILE") 2>&1
  build_target
  $UPLOAD_FIREBASE && upload_firebase
  print_summary
}

main "$@"
