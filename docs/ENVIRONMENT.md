# Environment

Three flavors: `dev`, `uat`, `prod`. Each has its own env file, native config, bundle id
and app name.

| | dev | uat | prod |
| --- | --- | --- | --- |
| Env file | `.env.dev` | `.env.uat` | `.env.prod` |
| Android id | `<id>.dev` | `<id>.uat` | `<id>` |
| iOS id | `<id>.dev` | `<id>.uat` | `<id>` |
| App name | `DEV-<name>` | `UAT-<name>` | `<name>` |

Native names and ids are in `android/app/build.gradle.kts` (product flavors) and
`ios/Flutter/{Debug,Profile,Release}-<flavor>.xcconfig`.

## Env files

Copy `.env.example` to `.env.<flavor>` and fill in real values. `.env.*` is gitignored,
only `.env.example` is committed.

| Key | Meaning |
| --- | --- |
| `ENV` | `dev`, `uat` or `prod` |
| `APP_NAME` | Display name inside the app |
| `API_BASE_URL` | Backend base URL. Required |
| `LANDING_PAGE_URL` | Public website link |
| `SENTRY_DSN` | Sentry project. Empty disables reporting |
| `SSL_CERTIFICATE_HASHES` | Comma-separated SHA-256 SPKI hashes. Empty disables pinning |
| `SHOW_DEBUG_BANNER` | `true` shows the environment banner |
| `ENABLE_LOGGING` | `true` enables verbose logs |
| `USE_MOCK_API` | `true` uses in-memory mocks instead of the backend |

Values are read with `String.fromEnvironment`, so they must arrive through
`--dart-define-from-file`. The app throws at start when `API_BASE_URL` or `APP_NAME` is
missing. Read config in code through `EnvironmentManager.config`.

## Running with a flavor

Always pass both flags: `--flavor <f> --dart-define-from-file=.env.<f>`.

```
make run            # dev
make uat            # uat
make prod           # prod
```

`scripts/build.sh` adds the flags for you. The VS Code launch configs in `.vscode/` do the
same and run the `Copy Config (<flavor>)` task first.

## Native Firebase config

Firebase files hold project keys, so they are kept encrypted in git.

```
config/<flavor>/GoogleService-Info.plist.enc   ->  ios/Runner/GoogleService-Info.plist
config/<flavor>/google-services.json.enc       ->  android/app/google-services.json
```

1. Download the two files for each Firebase project and put them in `config/<flavor>/`.
2. Set the secret: `export CONFIG_SECRET=...` or write it to `.config.secret`.
3. `./scripts/encrypt_configs.sh <flavor>`. Commit the `.enc` files only.
4. `./scripts/copy_configs.sh <flavor>` decrypts them into place. `build.sh` runs it for you.

Encryption is `openssl aes-256-cbc -pbkdf2`. Share the secret through a password manager,
never through git. `copy_configs.sh` first deletes the previous config files, so one flavor's
Firebase files never stay behind for the next. When the files or the secret are missing it
exits 0 for `dev` (a build without Firebase still starts) and fails for `uat` and `prod`.
The iOS build copies `ios/Runner/GoogleService-Info.plist` into the app when it exists.

## Mock mode

`USE_MOCK_API=true` swaps the remote datasources for in-memory mocks. Any OTP `123456`
logs in. Use it for UI work and demos without a backend. The app refuses to start with
`USE_MOCK_API=true` in production.

`ENV` in `.env.<flavor>` must match the flavor. The scripts stop when it does not.

## Renaming the template

```
./scripts/rename.sh my_shop com.acme.my_shop "My Shop"
```

It updates the package name, imports, Android namespace and application id, iOS bundle ids
per flavor, display names and the URL scheme. It does not touch Firebase projects, signing
keys or store listings. After it runs:

1. Create Firebase apps for the new ids and replace the config files.
2. Run `shorebird init` if you use code push and update `shorebird.yaml`.
3. Set up signing for Android and iOS.
4. Replace the launcher icons and native splash (`flutter_native_splash.yaml`).
