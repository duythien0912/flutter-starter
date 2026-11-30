# End-to-end tests

End-to-end flows use [Maestro](https://maestro.dev). Flows live in `.maestro/` and are run
by `scripts/e2e.sh`.

## Install

```
curl -Ls "https://get.maestro.mobile.dev" | bash
```

Connect an Android device or start an iOS simulator.

## Run

```
make e2e                                   # whole suite, android, dev
make e2e ARGS='--flavor uat'
make e2e ARGS='--platform ios .maestro/auth'
./scripts/e2e.sh .maestro/auth/login.yaml  # one flow
./scripts/e2e.sh --no-build                # reuse the installed app
```

The script builds the flavor, installs it, then runs the flows. Reports are written to
`build/e2e-report/` (`report.html`, `run.log`) and screenshots to `build/e2e-output/`.

## Parameters

Put test accounts in `.env.e2e` (gitignored, template `.env.e2e.example`). Every
`KEY=VALUE` is passed to Maestro as `-e KEY=VALUE`, and flows read it as `${KEY}`.
`APP_ID` is derived per platform: on Android from `android/app/build.gradle.kts` and the flavor
suffix, on iOS from `PRODUCT_BUNDLE_IDENTIFIER` in `ios/Flutter/Debug-<flavor>.xcconfig`.

For a run with no backend, use a flavor whose env file sets `USE_MOCK_API=true`. Any OTP
`123456` works.

## Write a flow

- One flow per user journey. Name the file for the journey: `auth/login.yaml`.
- Put steps shared by several flows in `.maestro/shared/` and pull them in with `runFlow:`.
  The runner skips `shared/` and `subflows/` as entry points.
- Start from a clean state: `launchApp` with `clearState: true`.
- Select by key or id, not by visible text, so a language change does not break the flow.
  Give the widget a `Semantics(identifier: ...)` (see `LoginKeys` in the login page) and match that id.
- Return to a known screen with a deeplink (`openLink`) instead of tapping through the nav bar.
- Wait with `extendedWaitUntil` on an element. Do not use fixed sleeps.
- A flow must not depend on another flow's side effects.

## Checks before a PR

Run the flows for the feature you changed. Attach the HTML report or a screen recording for
a user-visible flow change.
