# App Starter

Flutter starter with three flavors (dev, uat, prod), clean architecture, Cubit state,
`go_router`, Firebase, Sentry, remote strings, a shared UI kit, tests and a preview gallery.

## Prerequisites

- Flutter (stable, Dart 3.6 or newer). `flutter doctor` must pass for your target platform.
- Xcode and CocoaPods for iOS. Android Studio or the Android SDK for Android.
- Optional: [Maestro](https://maestro.dev) for end-to-end flows, Shorebird for code push,
  Firebase CLI for UAT distribution.

## Quick start

```
cp .env.example .env.dev      # fill in values; USE_MOCK_API=true runs with no backend
make setup                    # fetch packages
make run                      # dev flavor
```

With `USE_MOCK_API=true`, sign in with any phone number and OTP `123456`.

Firebase files are optional for a first run. Without them the app starts and skips push and
remote config. To add them, see `docs/ENVIRONMENT.md`.

## Make your own app

```
./scripts/rename.sh my_shop com.acme.my_shop "My Shop"
```

It renames the package, bundle ids, display names and URL scheme. Then replace the Firebase
configs, signing and icons (`docs/ENVIRONMENT.md`).

## Common commands

`make help` lists everything.

| Command | What it does |
| --- | --- |
| `make run` / `make uat` / `make prod` | Run a flavor |
| `make apk` / `aab` / `ipa` | Release builds |
| `make l10n` | Regenerate localizations after editing ARB files |
| `make check` | Analyze, format check and tests |
| `make previews` | Render widget previews to `build/previews/index.html` |
| `make e2e` | Maestro flows |
| `make deploy` | UAT and prod build and distribution |

## Where to add a feature

Create `lib/features/<name>/{data,domain,presentation}`, register it in
`lib/core/di/register_features.dart`, add a route in `lib/core/router/`, add strings to both
ARB files and a test under `test/features/<name>/`. Steps are in `docs/ARCHITECTURE.md`.

## Docs

| Doc | Topic |
| --- | --- |
| `docs/ARCHITECTURE.md` | Layers, folders, data flow, DI, routing |
| `docs/CONVENTIONS.md` | Code, UI, tests, git |
| `docs/ENVIRONMENT.md` | Flavors, env files, Firebase config, rename |
| `docs/LOCALIZATION.md` | ARB files, remote strings |
| `docs/PREVIEWS.md` | Widget preview gallery |
| `docs/E2E.md` | Maestro flows |
| `docs/RELEASE.md` | Deploy, versions, force update, code push |
| `scripts/README.md` | Script reference |
| `AGENTS.md` | Rules for AI coding agents |
