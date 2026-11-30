import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/core/router/screen_tracker.dart';
import 'package:app_starter/core/services/app_background_refresh_service.dart';
import 'package:app_starter/core/services/app_check_service.dart';
import 'package:app_starter/core/services/app_tracking_service.dart';
import 'package:app_starter/core/services/remote_config_service.dart';
import 'package:app_starter/core/services/remote_strings_service.dart';
import 'package:app_starter/features/analytics/data/datasources/analytics_datasource.dart';
import 'package:app_starter/features/analytics/data/datasources/composite_analytics_datasource.dart';
import 'package:app_starter/features/analytics/data/datasources/firebase_analytics_datasource.dart';
import 'package:app_starter/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:app_starter/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';
import 'package:app_starter/features/app_update/data/datasources/app_update_remote_datasource.dart';
import 'package:app_starter/features/app_update/data/repositories/app_update_repository_impl.dart';
import 'package:app_starter/features/app_update/domain/repositories/app_update_repository.dart';
import 'package:app_starter/features/app_update/domain/usecases/check_force_update_usecase.dart';
import 'package:app_starter/features/app_update/presentation/cubit/app_update_cubit.dart';
import 'package:app_starter/features/notification/domain/repositories/notification_repository.dart';
import 'package:app_starter/features/code_push/data/datasources/app_restarter.dart';
import 'package:app_starter/features/code_push/data/datasources/patch_config_remote_datasource.dart';
import 'package:app_starter/features/code_push/data/datasources/patch_restart_tracker.dart';
import 'package:app_starter/features/code_push/data/datasources/shorebird_code_push_datasource.dart';
import 'package:app_starter/features/code_push/domain/usecases/resolve_patch_action_usecase.dart';
import 'package:app_starter/features/code_push/presentation/cubit/code_push_cubit.dart';

Future<void> registerServices(GetIt getIt) async {
  getIt.registerLazySingleton<AppBackgroundRefreshService>(
    () => AppBackgroundRefreshService(
      eventBus: getIt<AppEventBus>(),
      connectivity: getIt<Connectivity>(),
      getUnreadCount: () => getIt<NotificationRepository>().getUnreadCount(),
    ),
  );

  getIt.registerLazySingleton<AppCheckService>(
    () => AppCheckService(logger: getIt<Logger>()),
  );

  getIt.registerLazySingleton<AppTrackingService>(
    () => AppTrackingService(logger: getIt<Logger>()),
  );

  getIt.registerLazySingleton<RemoteConfigService>(
    // Firebase.initializeApp() can fail (main carries on without it), and
    // FirebaseRemoteConfig.instance would then throw.
    () => Firebase.apps.isEmpty
        ? RemoteConfigService.unavailable(getIt<AppEventBus>())
        : RemoteConfigService(
            FirebaseRemoteConfig.instance,
            getIt<AppEventBus>(),
          ),
  );
  getIt.registerLazySingleton<RemoteStringsService>(
    () => RemoteStringsService(getIt<RemoteConfigService>()),
  );

  getIt.registerLazySingleton<FirebaseAnalyticsDatasource>(
    () => FirebaseAnalyticsDatasource(),
  );
  getIt.registerLazySingleton<AnalyticsDatasource>(
    () => CompositeAnalyticsDatasource(
      datasources: [getIt<FirebaseAnalyticsDatasource>()],
    ),
  );
  getIt.registerLazySingleton<AnalyticsRepository>(
    () => AnalyticsRepositoryImpl(datasource: getIt<AnalyticsDatasource>()),
  );
  getIt.registerLazySingleton<ScreenTracker>(
    () => ScreenTracker(track: (params) => getIt<TrackEventUseCase>()(params)),
  );
  getIt.registerLazySingleton<TrackEventUseCase>(
    () => TrackEventUseCase(
      repository: getIt<AnalyticsRepository>(),
      screenName: () => getIt<ScreenTracker>().currentScreen,
    ),
  );

  getIt.registerLazySingleton<AppUpdateRemoteDatasource>(
    () => FirebaseAppUpdateRemoteDatasource(getIt<RemoteConfigService>()),
  );
  getIt.registerLazySingleton<AppUpdateRepository>(
    () => AppUpdateRepositoryImpl(getIt<AppUpdateRemoteDatasource>()),
  );
  getIt.registerLazySingleton<CheckForceUpdateUseCase>(
    () => CheckForceUpdateUseCase(getIt<AppUpdateRepository>()),
  );
  getIt.registerLazySingleton<AppUpdateCubit>(
    () => AppUpdateCubit(
      getIt<CheckForceUpdateUseCase>(),
      getIt<AppEventBus>(),
      trackEvent: getIt<TrackEventUseCase>(),
    ),
    dispose: (cubit) => cubit.close(),
  );

  getIt.registerLazySingleton<ShorebirdUpdater>(() => ShorebirdUpdater());
  getIt.registerLazySingleton<ShorebirdCodePushDatasource>(
    () => ShorebirdCodePushDatasourceImpl(getIt<ShorebirdUpdater>()),
  );
  getIt.registerLazySingleton<PatchConfigRemoteDatasource>(
    () => FirebasePatchConfigRemoteDatasource(getIt<RemoteConfigService>()),
  );
  getIt.registerLazySingleton<ResolvePatchActionUseCase>(
    () => const ResolvePatchActionUseCase(),
  );
  getIt.registerLazySingleton<AppRestarter>(() => const PlatformAppRestarter());
  getIt.registerLazySingleton<PatchRestartTracker>(
    () => const PrefsPatchRestartTracker(),
  );
  getIt.registerLazySingleton<CodePushCubit>(
    () => CodePushCubit(
      shorebird: getIt<ShorebirdCodePushDatasource>(),
      patchConfig: getIt<PatchConfigRemoteDatasource>(),
      resolver: getIt<ResolvePatchActionUseCase>(),
      eventBus: getIt<AppEventBus>(),
      trackEvent: getIt<TrackEventUseCase>(),
      restarter: getIt<AppRestarter>(),
      restartTracker: getIt<PatchRestartTracker>(),
    ),
    dispose: (cubit) => cubit.close(),
  );
}
