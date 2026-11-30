import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/core/config/environment_config.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/core/network/core_network_client.dart';
import 'package:app_starter/core/router/app_deeplink_handler.dart';
import 'package:app_starter/core/router/screen_tracker.dart';
import 'package:app_starter/core/services/language_service.dart';
import 'package:app_starter/core/services/remote_config_service.dart';
import 'package:app_starter/core/services/remote_strings_service.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:app_starter/features/auth/data/datasources/mock_auth_remote_datasource.dart';
import 'package:app_starter/features/auth/data/datasources/otp_auth_remote_datasource.dart';
import 'package:app_starter/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/logout_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/otp_login_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/refresh_current_user.dart';
import 'package:app_starter/features/auth/domain/usecases/request_otp_usecase.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_cubit.dart';
import 'package:app_starter/features/notification/data/datasources/mock_notification_datasource.dart';
import 'package:app_starter/features/notification/data/datasources/notification_datasource.dart';
import 'package:app_starter/features/notification/data/datasources/remote_notification_datasource.dart';
import 'package:app_starter/features/notification/data/repositories/notification_repository_impl.dart';
import 'package:app_starter/features/notification/domain/repositories/notification_repository.dart';
import 'package:app_starter/features/notification/domain/usecases/get_notification_inbox_messages_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/get_notification_unread_count_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/invalidate_device_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/is_notification_permission_enabled_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/mark_all_notifications_as_read_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/mark_notification_as_read_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/sync_user_token_usecase.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/profile/data/datasources/legal_documents_remote_datasource.dart';
import 'package:app_starter/features/profile/data/datasources/mock_legal_documents_remote_datasource.dart';
import 'package:app_starter/features/profile/data/repositories/legal_documents_repository_impl.dart';
import 'package:app_starter/features/profile/domain/repositories/legal_documents_repository.dart';
import 'package:app_starter/features/profile/domain/usecases/get_legal_documents_usecase.dart';
import 'package:app_starter/features/profile/presentation/cubit/legal_documents_cubit.dart';
import 'package:app_starter/features/settings/data/datasources/close_account_remote_datasource.dart';
import 'package:app_starter/features/settings/data/datasources/mock_close_account_remote_datasource.dart';
import 'package:app_starter/features/settings/data/repositories/close_account_repository_impl.dart';
import 'package:app_starter/features/settings/domain/repositories/close_account_repository.dart';
import 'package:app_starter/features/settings/domain/usecases/close_account_usecase.dart';
import 'package:app_starter/features/settings/presentation/cubit/delete_account_cubit.dart';
import 'package:app_starter/features/settings/presentation/cubit/settings_cubit.dart';

Future<void> registerFeatures(GetIt getIt) async {
  final useMock = EnvironmentManager.config.useMockApi;
  AppLocalizations getLocalizations() =>
      getIt<RemoteStringsService>().lookup(getIt<LanguageService>().locale);

  // Auth
  getIt.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(secureStorage: getIt<FlutterSecureStorage>()),
  );
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => useMock
        ? MockAuthRemoteDataSource(getLocalizations: getLocalizations)
        : AuthRemoteDataSourceImpl(
            networkClient: getIt<CoreNetworkClient>(),
            getLocalizations: getLocalizations,
          ),
  );
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: getIt<AuthRemoteDataSource>(),
      localDataSource: getIt<AuthLocalDataSource>(),
    ),
  );
  getIt.registerFactory<GetCurrentUserUseCase>(
    () => GetCurrentUserUseCase(getIt<AuthRepository>()),
  );
  getIt.registerFactory<LogoutUseCase>(
    () => LogoutUseCase(getIt<AuthRepository>()),
  );
  getIt.registerFactory<RefreshCurrentUserUseCase>(
    () => RefreshCurrentUserUseCase(getIt<AuthRepository>()),
  );
  getIt.registerFactory<RequestOtpUseCase>(
    () => RequestOtpUseCase(getIt<AuthRepository>()),
  );
  getIt.registerFactory<OtpLoginUseCase>(
    () => OtpLoginUseCase(getIt<AuthRepository>()),
  );

  // Notification
  getIt.registerLazySingleton<NotificationDatasource>(
    () => useMock
        ? MockNotificationDatasource()
        : RemoteNotificationDatasource(
            networkClient: getIt<CoreNetworkClient>(),
            secureStorage: getIt<FlutterSecureStorage>(),
            trackEvent: getIt<TrackEventUseCase>(),
            localDataSource: getIt<AuthLocalDataSource>(),
          ),
  );
  getIt.registerLazySingleton<NotificationRepository>(
    () => NotificationRepositoryImpl(
      datasource: getIt<NotificationDatasource>(),
    ),
  );
  getIt.registerFactory<GetNotificationInboxMessagesUseCase>(
    () => GetNotificationInboxMessagesUseCase(getIt<NotificationRepository>()),
  );
  getIt.registerFactory<GetNotificationUnreadCountUseCase>(
    () => GetNotificationUnreadCountUseCase(getIt<NotificationRepository>()),
  );
  getIt.registerFactory<IsNotificationPermissionEnabledUseCase>(
    () => IsNotificationPermissionEnabledUseCase(
      getIt<NotificationRepository>(),
    ),
  );
  getIt.registerFactory<MarkNotificationAsReadUseCase>(
    () => MarkNotificationAsReadUseCase(getIt<NotificationRepository>()),
  );
  getIt.registerFactory<MarkAllNotificationsAsReadUseCase>(
    () => MarkAllNotificationsAsReadUseCase(getIt<NotificationRepository>()),
  );
  getIt.registerFactory<SyncUserTokenUseCase>(
    () => SyncUserTokenUseCase(getIt<NotificationRepository>()),
  );
  getIt.registerFactory<InvalidateDeviceUseCase>(
    () => InvalidateDeviceUseCase(getIt<NotificationRepository>()),
  );
  getIt.registerLazySingleton<NotificationCubit>(
    () => NotificationCubit(
      getNotificationInboxMessagesUseCase:
          getIt<GetNotificationInboxMessagesUseCase>(),
      getNotificationUnreadCountUseCase:
          getIt<GetNotificationUnreadCountUseCase>(),
      isNotificationPermissionEnabledUseCase:
          getIt<IsNotificationPermissionEnabledUseCase>(),
      markNotificationAsReadUseCase: getIt<MarkNotificationAsReadUseCase>(),
      markAllNotificationsAsReadUseCase:
          getIt<MarkAllNotificationsAsReadUseCase>(),
      eventBus: getIt<AppEventBus>(),
      logger: getIt<Logger>(),
    ),
    dispose: (cubit) => cubit.close(),
  );

  getIt.registerLazySingleton<AppDeeplinkHandler>(
    () => AppDeeplinkHandler(
      screenTracker: getIt<ScreenTracker>(),
      trustedWebHosts: {
        for (final url in [
          EnvironmentManager.config.apiBaseUrl,
          EnvironmentManager.config.landingPageUrl,
        ])
          if (Uri.tryParse(url)?.host case final String host
              when host.isNotEmpty)
            host,
      },
    ),
  );

  // Cubits
  getIt.registerFactory<AuthCubit>(
    () => AuthCubit(
      logoutUseCase: getIt<LogoutUseCase>(),
      getCurrentUserUseCase: getIt<GetCurrentUserUseCase>(),
      refreshCurrentUserUseCase: getIt<RefreshCurrentUserUseCase>(),
      authRepository: getIt<AuthRepository>(),
      syncUserTokenUseCase: getIt<SyncUserTokenUseCase>(),
      invalidateDeviceUseCase: getIt<InvalidateDeviceUseCase>(),
      logger: getIt<Logger>(),
      remoteConfigService: getIt<RemoteConfigService>(),
      onLogout: () {
        getIt<NotificationCubit>().clearForLogout();
        unawaited(getIt<CoreNetworkClient>().clearCache());
      },
    ),
  );
  getIt.registerFactory<PhoneAuthCubit>(
    () => PhoneAuthCubit(
      requestOtpUseCase: getIt<RequestOtpUseCase>(),
      otpLoginUseCase: getIt<OtpLoginUseCase>(),
      onAuthenticated: (_) {},
    ),
  );

  // Settings
  getIt.registerFactory<SettingsCubit>(
    () => SettingsCubit(
      invalidateDeviceUseCase: getIt<InvalidateDeviceUseCase>(),
      syncUserTokenUseCase: getIt<SyncUserTokenUseCase>(),
    ),
  );
  getIt.registerLazySingleton<CloseAccountRemoteDataSource>(
    () => useMock
        ? const MockCloseAccountRemoteDataSource()
        : CloseAccountRemoteDataSourceImpl(
            networkClient: getIt<CoreNetworkClient>(),
          ),
  );
  getIt.registerLazySingleton<CloseAccountRepository>(
    () => CloseAccountRepositoryImpl(
      remoteDataSource: getIt<CloseAccountRemoteDataSource>(),
    ),
  );
  getIt.registerFactory<CloseAccountUseCase>(
    () => CloseAccountUseCase(getIt<CloseAccountRepository>()),
  );
  getIt.registerFactory<DeleteAccountCubit>(
    () => DeleteAccountCubit(closeAccountUseCase: getIt<CloseAccountUseCase>()),
  );

  // Profile
  getIt.registerLazySingleton<LegalDocumentsRemoteDataSource>(
    () => useMock
        ? const MockLegalDocumentsRemoteDataSource()
        : LegalDocumentsRemoteDataSourceImpl(
            networkClient: getIt<CoreNetworkClient>(),
            getLocalizations: getLocalizations,
          ),
  );
  getIt.registerLazySingleton<LegalDocumentsRepository>(
    () => LegalDocumentsRepositoryImpl(
      remoteDataSource: getIt<LegalDocumentsRemoteDataSource>(),
    ),
  );
  getIt.registerFactory<GetLegalDocumentsUseCase>(
    () => GetLegalDocumentsUseCase(getIt<LegalDocumentsRepository>()),
  );
  getIt.registerFactory<LegalDocumentsCubit>(
    () => LegalDocumentsCubit(
      getLegalDocumentsUseCase: getIt<GetLegalDocumentsUseCase>(),
    ),
  );
}
