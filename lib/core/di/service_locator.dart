import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import '../config/environment_config.dart';
import '../events/app_event_bus.dart';
import '../storage/app_secure_storage.dart';
import '../network/core_network_client.dart';
import '../services/language_service.dart';
import '../services/remote_strings_service.dart';
import 'package:app_starter/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:app_starter/features/auth/data/refresh_access_token.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'register_features.dart';
import 'register_services.dart';

final getIt = GetIt.instance;

AppLocalizations _appLocalizations() =>
    getIt<RemoteStringsService>().lookup(getIt<LanguageService>().locale);

void Function()? _onUnauthorizedCallback;

void setUnauthorizedCallback(void Function() callback) {
  _onUnauthorizedCallback = callback;
}

Future<void> setupDependencyInjection() async {
  final logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  logger.i('Initializing Dependency Injection...');

  getIt.registerLazySingleton<Logger>(() => logger);

  getIt.registerLazySingleton<FlutterSecureStorage>(() => appSecureStorage);

  getIt.registerLazySingleton<Connectivity>(() => Connectivity());

  getIt.registerSingletonAsync<LanguageService>(
    () async {
      final service = LanguageService();
      await service.initialize();
      return service;
    },
  );

  getIt.registerLazySingleton<AppEventBus>(() => AppEventBus());

  getIt.registerSingletonAsync<CoreNetworkClient>(
    () async => await CoreNetworkClient.create(
      certificateHashes: EnvironmentManager.config.sslCertificateHashes,
      getLocalizations: _appLocalizations,
      onGetToken: () async {
        try {
          return (await getIt<AuthLocalDataSource>().getTokens())?.accessToken;
        } catch (e) {
          getIt<Logger>().w('Failed to get access token: $e');
          return null;
        }
      },
      onRefreshToken: () => refreshAccessToken(
        getIt<AuthRepository>(),
        getIt<AuthLocalDataSource>(),
      ),
      onUnauthorized: () async {
        try {
          await getIt<AuthLocalDataSource>().clearAuthData();
          _onUnauthorizedCallback?.call();
          getIt<Logger>().w('User unauthorized - session cleared');
        } catch (e) {
          getIt<Logger>().e('Error during unauthorized handler: $e');
        }
      },
    ),
  );

  await getIt.isReady<CoreNetworkClient>();

  await registerServices(getIt);
  await registerFeatures(getIt);

  logger.i('Dependency Injection setup complete');
}

Future<void> resetDependencyInjection() async {
  await getIt.reset();
}
