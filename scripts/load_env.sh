#!/bin/bash
# Resolve a flavor and its .env file. Source it, do not execute it.
#
#   source scripts/load_env.sh <dev|uat|prod>
#
# Aborts when ENV inside .env.<flavor> does not match the flavor.
#
# Exports:
#   FLAVOR            dev, uat or prod
#   ENV_FILE          .env.<flavor> (must exist)
#   DART_DEFINE_ARGS  --dart-define-from-file=.env.<flavor>
#
# Also accepts the long names: development, staging, production.

_flavor_in="${1:-dev}"

case "$_flavor_in" in
  dev|development) FLAVOR="dev" ;;
  uat|staging)     FLAVOR="uat" ;;
  prod|production) FLAVOR="prod" ;;
  *)
    echo "Invalid flavor: $_flavor_in (use dev, uat or prod)" >&2
    return 1 2>/dev/null || exit 1
    ;;
esac

ENV_FILE=".env.${FLAVOR}"

if [ ! -f "$ENV_FILE" ]; then
  echo "Missing $ENV_FILE. Run: cp .env.example $ENV_FILE and fill in the values." >&2
  return 1 2>/dev/null || exit 1
fi

_env_value="$(sed -n 's/^ENV=//p' "$ENV_FILE" | tail -1 | tr -d "\"' \r")"
case "$_env_value" in
  dev|development) _env_flavor="dev" ;;
  uat|staging|stg) _env_flavor="uat" ;;
  prod|production) _env_flavor="prod" ;;
  *) _env_flavor="" ;;
esac
if [ "$_env_flavor" != "$FLAVOR" ]; then
  echo "$ENV_FILE sets ENV='${_env_value}' but the flavor is '$FLAVOR'. Fix ENV in $ENV_FILE." >&2
  return 1 2>/dev/null || exit 1
fi

DART_DEFINE_ARGS="--dart-define-from-file=${ENV_FILE}"

export FLAVOR ENV_FILE DART_DEFINE_ARGS
