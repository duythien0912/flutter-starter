# AGENTS.md

Flutter app starter (package `app_starter`). Flavors: dev, uat, prod. Read the doc in
`docs/` that matches the task before you change code.

## Commands

- `make run` runs dev. `make uat` and `make prod` run the other flavors.
- Never call `flutter run` or `flutter build` without `--flavor <f> --dart-define-from-file=.env.<f>`.
  Use `make` or `scripts/build.sh`.
- `make check` runs analyze, format check and tests. Run it before you finish.
- Use `flutter analyze --no-pub <files>` and `flutter test --no-pub <files>` while you work.
  Run the full suite once at the end.
- `make l10n` after any ARB change. `make gen` after changing a `json_serializable` model.
- `make previews` renders the widget gallery to `build/previews/index.html`.
- iOS builds run under bash, not zsh.

## Structure

- `lib/core`: app-wide infrastructure (config, DI, network, router, services, theme).
- `lib/features/<name>/{data,domain,presentation}`: one folder per feature.
- `lib/shared`: code used by two or more features (widgets, styles, extensions, SafeCubit).
- `test/`: mirrors `lib/`. Helpers in `test/helpers/`. Previews in `test/previews/`.
- Details: `docs/ARCHITECTURE.md`.

## Architecture rules

- Flow: Page -> Cubit -> UseCase -> Repository -> DataSource -> `CoreNetworkClient`.
- Domain code does not import Flutter or Dio.
- Repositories extend `BaseRepository` and return `Either<Failure, T>` through
  `handleRepositoryCall`. Do not throw from a repository.
- Cubits extend `SafeCubit`. Share a Cubit across pages with `context.read` or
  `BlocProvider.value`, not a second instance.
- Register dependencies in `lib/core/di/register_features.dart`. Routes are constants in
  `app_routes.dart`.
- Branch on status codes and failure types, never on server message text.
- A `null` API field hides the element. `0` is a value and shows.
- Do not rebuild backend rules in the app. Render what the endpoint returns.

## UI rules

- Sizes use the extensions with raw design numbers (design size 375x812): `.fw` for width,
  height, spacing and icons, `.fr` for radius, `.sp.figma` for text. Do not invent conversions.
- Do not set `fontFamily` in a `TextStyle`. The theme provides it.
- Colors, text styles and dimens come from `lib/shared/styles`.
- Look in `lib/shared/widgets` before you draw an element. Reuse it.
- Do not hard-code status bar or safe-area heights. Read `MediaQuery`.
- Error, empty and loading states use `ErrorPage`, `WErrorSection`, `WEmptySection`, `WShimmer`.
- Icons and images come from the design export, not a guess. Register new asset folders in
  `pubspec.yaml`.
- Every user-visible string is in `lib/l10n/app_vi.arb` (template) and `app_en.arb`.
  Never hard-code text. Do not edit generated localization files.

## Tests

- Mirror the file path under `test/`. Copy the style of `test/shared/cubits/safe_cubit_test.dart`
  and `test/core/data/base_repository_test.dart`.
- Group name plus test name read as one sentence: one Given, one when, one then.
- Declare each scenario explicitly. No loops or parameter tables for business cases.
- Test behavior (what the user sees, state, results), not call counts or private members.
- Expected values come from the spec, not from the code's own output. Never change an
  expectation to make a bug pass.
- Use `pumpApp`, `buildFakeNetworkClient`, `useCleanDi` from `test/helpers/`.
- Do not assert text wrap or fit in widget tests. Check those in previews.

## Previews

- After a UI change, add or update the entry in `test/previews/registry.dart`, run
  `make previews` and open the PNGs. Look for placeholder squares, blank frames, overflow
  stripes and clipped text.
- Preview and test tooling never edits `lib/`.
- See `docs/PREVIEWS.md`.

## Style

- Keep the diff to what the task needs. No unrelated refactors or reformatting.
- Comments only for a non-obvious reason, one line. No change history, no doc blocks that
  restate code.
- Files are `snake_case.dart`. No `_v2` or `_new` suffixes.
- Reuse existing packages and platform channels before you add one.

## Safety

- Never commit secrets: `.env.*` (except `.env.example`), `.config.secret`, plaintext
  `GoogleService-Info.plist` and `google-services.json`, `.env.deploy`, `.env.e2e`.
- Firebase files are stored encrypted in `config/<flavor>/*.enc`. See `docs/ENVIRONMENT.md`.
- Do not commit or push unless asked. Branch from the latest base, one concern per branch.
- Commit messages are one line. PR text is short and plain, written from the full diff.

## Where things are

| Task | Doc |
| --- | --- |
| Add a feature, DI, routing | `docs/ARCHITECTURE.md` |
| Code and test style | `docs/CONVENTIONS.md` |
| Flavors, env files, Firebase config, rename | `docs/ENVIRONMENT.md` |
| Strings, remote strings | `docs/LOCALIZATION.md` |
| Preview gallery | `docs/PREVIEWS.md` |
| Maestro flows | `docs/E2E.md` |
| Build, deploy, force update, code push | `docs/RELEASE.md` |
