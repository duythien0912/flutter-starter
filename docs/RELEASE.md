# Release

`scripts/deploy.sh` builds UAT and production artifacts and distributes what it can.
Store uploads stay manual.

```
make deploy                                  # menu
./scripts/deploy.sh uat android-apk
./scripts/deploy.sh prod android-aab
./scripts/deploy.sh prod ios
```

| Target | Output | Next step |
| --- | --- | --- |
| uat `android-apk` | APK | Uploaded to Firebase App Distribution |
| uat `ios` | Archive | Upload with Transporter to TestFlight |
| prod `android-apk` | APK | Direct distribution |
| prod `android-aab` | AAB | Upload to Google Play |
| prod `ios` | Archive | Upload with Transporter to App Store |

## Setup

1. Copy `.env.deploy.example` to `.env.deploy` and fill in the Firebase values
   (`FIREBASE_APP_ID`, `FIREBASE_TOKEN` or `GOOGLE_APPLICATION_CREDENTIALS`, optional testers
   and groups). Install `firebase-tools` for the UAT upload.
2. Make sure the encrypted Firebase configs for the flavor are in `config/<flavor>/` and the
   config secret is set (see `docs/ENVIRONMENT.md`).
3. Android: configure release signing in `android/` (`android/key.properties` with `keyAlias`, `keyPassword`, `storeFile`, `storePassword`). A prod release build fails without it; dev and uat fall back to the debug key. iOS: signing in Xcode.

## Versions

- Version name is `MAJOR.MINOR.PATCH`, asked at the prompt.
- Prod build number is an integer you enter. It must go up with every store upload.
- UAT build number is automatic: years since `PRODUCT_LAUNCH_YEAR` plus month, day, hour
  and minute.
- The script writes the version to `pubspec.yaml` for the build and restores the old
  line when it exits. Commit the version bump yourself for a prod release.
- Set `RELEASE_NOTES="text"` to skip the notes prompt.

## iOS

iOS builds run under bash. After `flutter build ipa`, open the `.xcarchive` and check it
appears in Xcode Organizer before uploading.

## Force update

`app_update` reads the minimum version and store URL from Firebase Remote Config
(`force_update_minimum_version_<platform>`, `force_update_store_url_<platform>`). Raise the
minimum version to block old builds.

## Code push (Shorebird)

Patches ship Dart changes without a store release. They need Shorebird set up.

1. `shorebird init`, then put the ids in `shorebird.yaml`.
2. Release with `SHOREBIRD_MODE=release ./scripts/deploy.sh prod android-aab`.
3. Patch with `SHOREBIRD_MODE=patch SHOREBIRD_PATCH_VERSION=1.2.0+45 ./scripts/deploy.sh ...`.
   The version is the release to patch.

The app applies patches through `lib/features/code_push`. The Remote Config key
`shorebird_patch_config` sets how a patch is applied: `severity` (default `silent`) and
`min_patch`. Native changes (plugins, assets, permissions) need a store release, not a patch.

## Checklist

1. `make check`
2. Version and build number agreed
3. Remote strings and Remote Config values for the release are published
4. `make deploy`
5. Install the artifact and run the smoke flow (`make e2e`)
6. Upload to the store, tag the release
