# Scripts

Run everything from the project root. Most scripts have a `make` target.

| Script | What it does | Make target |
| --- | --- | --- |
| `build.sh <run\|apk\|debug-apk\|appbundle\|ipa> <flavor> [platform]` | Copies configs, generates l10n, then runs or builds with the flavor flags. `run` uses the first connected device of `[platform]`, or `DEVICE=<id>` | `make run`, `make apk`, ... |
| `load_env.sh` | Sourced by other scripts. Exports `FLAVOR`, `ENV_FILE`, `DART_DEFINE_ARGS` | - |
| `copy_configs.sh <flavor>` | Decrypts the Firebase files for a flavor, deleting the old ones first. Missing files or secret: exit 0 for dev, fail for uat and prod | VS Code pre-launch task |
| `encrypt_configs.sh <flavor>` | Encrypts `config/<flavor>/*` into `.enc` files you can commit | - |
| `deploy.sh [uat\|prod] [target]` | Builds and distributes. Menu when run with no arguments | `make deploy` |
| `e2e.sh [flags] [target]` | Builds, installs and runs Maestro flows | `make e2e` |
| `rename.sh` | One-time rename of the template into your app. Safe to run again | - |
| `generate_remote_localizations.dart` | Generates the remote-aware localization classes from the ARB files | `make l10n` |

## Flavor flags

Every build and run passes `--flavor <f> --dart-define-from-file=.env.<f>`. Do not call
`flutter run` or `flutter build` without them.

## Config secret

`copy_configs.sh` and `encrypt_configs.sh` read the secret from `CONFIG_SECRET` or the
gitignored `.config.secret` file. See `docs/ENVIRONMENT.md`.

## Notes

- iOS builds must run under bash. zsh breaks the define arguments.
- `deploy.sh` restores the `pubspec.yaml` version when it exits.
- Each script prints its usage in the first lines of the file and with `--help` where noted.
