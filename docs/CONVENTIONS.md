# Conventions

## Code

- Run `make check` before a PR. It runs analyze, format check and tests.
- Files are `snake_case.dart`. Classes are `PascalCase`. Private members start with `_`.
- Feature folders follow `data` / `domain` / `presentation`. No `_v2` or `_new` suffixes.
- Cubits extend `SafeCubit`, so a late result after close is ignored.
- Repositories return `Either<Failure, T>`. Never throw from a repository.
- Branch on structured values (status code, failure type), not on server message text.
- A `null` field from the API hides the element. `0` is a value and shows.
- Do not rebuild backend rules in the app. Show what the endpoint returns.
- Comments only for a non-obvious reason, one line. No change history.

## UI

- Use the scale extensions with raw design numbers: `.fw` for width, height, spacing and
  icons, `.fr` for radius, `.sp.figma` for text. The design size is 375x812.
- Do not set `fontFamily` in a `TextStyle`. The theme provides it.
- Colors, text styles and dimens come from `shared/styles`. Do not hard-code them.
- Look in `shared/widgets` before drawing an element. Reuse it as other pages do.
- Never hard-code status bar or safe-area heights. Read `MediaQuery` padding.
- States:
  - A full-page error uses `ErrorPage`. A section error uses `WErrorSection` at the
    container's level.
  - Empty uses `WEmptySection`. Retry uses `AccentPillButton` or the section's retry.
  - Loading uses `WShimmer`, shaped like the loaded view.
- Icons and images come from the design export. Put them in `assets/icons` and
  `assets/images`, and register the folder in `pubspec.yaml`.

## Strings

All user text is in the ARB files. See `docs/LOCALIZATION.md`.

## Tests

Tests live in `test/`, mirroring `lib/`. Helpers are in `test/helpers/`.

- Group name plus test name read as one sentence: one Given, one when, one then.
- Declare each scenario explicitly. No loops or parameter tables for business cases.
- Test behavior: what the user sees, state and results. Do not assert call counts or
  private members.
- Expected values come from the spec, not from the code's own output.
- One outcome per test. Tests must not depend on each other.
- Do not assert text wrap or fit in widget tests. Check those in previews.
- Name tests after the spec item they check when a ticket or spec exists.

Helpers:

| File | Use |
| --- | --- |
| `helpers/pump_app.dart` | `pumpApp(tester, widget)` with theme, localization, phone-size surface |
| `helpers/fake_network.dart` | `buildFakeNetworkClient` with a scripted Dio adapter |
| `helpers/test_di.dart` | `useCleanDi()`, `registerFake<T>()` for `get_it` |
| `helpers/test_fonts.dart` | Real fonts for text in renders |
| `helpers/fixtures.dart` | Load JSON from `test/fixtures` |

Examples to copy: `test/shared/cubits/safe_cubit_test.dart` (bloc_test) and
`test/core/data/base_repository_test.dart` (repository).

## Git

- Branch from the latest base. Name it `<user>/<ticket>-<slug>`.
- One concern per branch and PR.
- Commit message: one line. PR text: short, plain, from the full diff against the base.
- Never commit secrets: `.env.*` with real values, `.config.secret`, plaintext Firebase files,
  `.env.deploy`, `.env.e2e`.
