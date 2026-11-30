# Architecture

Feature-first clean architecture. Each feature has `data`, `domain` and `presentation`.
State is held in Cubits. Dependencies come from `get_it`. Navigation uses `go_router`.

## Folders

```
lib/
  main.dart            Entry: environment, Sentry, Firebase, DI, runApp
  app.dart             MaterialApp.router, theme, localization, connectivity banner
  core/                App-wide infrastructure, no feature code
    config/            Environment and EnvironmentConfig (read from --dart-define)
    constants/         App constants (storage keys)
    data/              BaseRepository
    di/                service_locator.dart, register_services.dart, register_features.dart
    error/             Failure (domain) and exceptions (data)
    events/            AppEventBus
    l10n/              Remote-aware localization classes (generated)
    network/           CoreNetworkClient (Dio), ApiResponse, header provider
    router/            Routes, GoRouter, deeplink handler, shell with nav bar
    services/          Language, remote config, remote strings, Firebase messaging, Sentry
    theme/             AppTheme
  features/<name>/
    data/              datasources, models, repositories (impl)
    domain/            entities, repository interfaces, usecases
    presentation/      cubit, pages, widgets
  shared/              Used by two or more features
    cubits/            SafeCubit
    domain/entities/   Shared entities (User)
    extensions/        num, string, date_time
    styles/            Colors, dimens, text styles, figma_scale
    widgets/           UI kit (WButton, WSheet, WDialog, WEmptySection, ...)
    utils/             Toast and other helpers
  l10n/                ARB files and generated AppLocalizations
```

Bundled features: `auth` (phone and OTP), `home`, `profile`, `settings` (close account),
`notification`, `splash`, `app_update`, `code_push`, `analytics`.

## Data flow

```
Page -> Cubit -> UseCase -> Repository (interface) -> RepositoryImpl -> DataSource -> CoreNetworkClient
```

- DataSources throw exceptions (`ServerException`, `NetworkException`, ...).
- `RepositoryImpl extends BaseRepository` and wraps each call in `handleRepositoryCall`,
  which maps exceptions to a `Failure` and returns `Either<Failure, T>`.
- UseCases call the repository and return the `Either`.
- Cubits fold the `Either` into state. Pages render state.
- Domain code does not import Flutter or Dio.

## Dependency injection

`setupDependencyInjection()` in `core/di/service_locator.dart` registers core services
(logger, secure storage, language, network client, remote config). Feature wiring goes in
`register_features.dart`. Pages get a Cubit with `BlocProvider`.

Use `context.read` or `BlocProvider.value` for state shared across pages. Do not create a
second instance of a shared Cubit.

## Network

`CoreNetworkClient` wraps Dio. It adds the token, headers, a cache, a retry interceptor
(connection errors retry with 1, 2 and 4 second delays) and optional SSL pinning from
`SSL_CERTIFICATE_HASHES`. A 401 calls the callback set with `setUnauthorizedCallback`.

## Mock mode

`USE_MOCK_API=true` in the env file swaps remote datasources for in-memory mocks (auth and
close account). Any OTP `123456` works. Use it to run the app with no backend.

## Routing

Routes are constants in `core/router/app_routes.dart`. `app_router.dart` has the
`StatefulShellRoute` for the tab pages (`shellRootPaths`) and a `redirect` hook for guards.
Deeplinks go through `app_deeplink_handler.dart`.

## Adding a feature

1. Create `lib/features/<name>/{data,domain,presentation}`.
2. Add the entity, repository interface and usecase in `domain`.
3. Add the model, datasource and `RepositoryImpl` in `data`. Extend `BaseRepository`.
4. Register datasource, repository and usecases in `register_features.dart`.
5. Add the Cubit, state and page in `presentation`.
6. Add the route constant and `GoRoute`.
7. Add strings to both ARB files, then `make l10n`.
8. Add a test next to the code under `test/features/<name>/`.
9. Add a preview entry for the page (see `docs/PREVIEWS.md`).
