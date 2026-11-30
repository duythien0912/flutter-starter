import 'dart:async';

import 'package:app_starter/core/config/environment_config.dart';
import 'package:app_starter/core/constants/app_constants.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/core/services/language_service.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/logout_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/otp_login_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/refresh_current_user.dart';
import 'package:app_starter/features/auth/domain/usecases/request_otp_usecase.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_state.dart';
import 'package:app_starter/features/notification/domain/entities/notification_message.dart';
import 'package:app_starter/features/notification/domain/repositories/notification_repository.dart';
import 'package:app_starter/features/notification/domain/usecases/get_notification_inbox_messages_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/get_notification_unread_count_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/invalidate_device_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/is_notification_permission_enabled_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/mark_all_notifications_as_read_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/mark_notification_as_read_usecase.dart';
import 'package:app_starter/features/notification/domain/usecases/sync_user_token_usecase.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_cubit.dart';
import 'package:app_starter/features/notification/presentation/cubit/notification_state.dart';
import 'package:app_starter/features/profile/domain/entities/legal_document.dart';
import 'package:app_starter/features/profile/domain/repositories/legal_documents_repository.dart';
import 'package:app_starter/features/profile/domain/usecases/get_legal_documents_usecase.dart';
import 'package:app_starter/features/profile/presentation/cubit/legal_documents_cubit.dart';
import 'package:app_starter/features/settings/domain/repositories/close_account_repository.dart';
import 'package:app_starter/features/settings/domain/usecases/close_account_usecase.dart';
import 'package:app_starter/features/settings/presentation/cubit/delete_account_cubit.dart';
import 'package:app_starter/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:app_starter/features/settings/presentation/cubit/settings_state.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Fakes and seeded cubits for the feature previews.
///
/// A page is pumped with a cubit parked in a fixed state, or with a repository
/// that answers a fixed way. Nothing here touches the network or a platform
/// channel, and nothing under `lib/` knows it exists.

mixin _Unstubbed {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

// ── Environment, version, system chrome ──────────────────────────────────────

/// A phone's status bar (top) and home indicator (bottom), so safe-area
/// padding on the pages shows up the way it does on a device.
void fakeSystemInsets(WidgetTester tester) {
  const insets = FakeViewPadding(top: 47, bottom: 34);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
}

/// Gives the pages what `main()` sets up: an environment config (legal
/// documents read the landing page URL) and an app version.
///
/// `EnvironmentManager.initialize` throws on the missing `--dart-define`s only
/// after it stored the dev config, which is all a page needs.
Future<void> setUpAppGlobals(WidgetTester tester) async {
  if (!EnvironmentManager.isInitialized) {
    try {
      EnvironmentManager.initialize('dev');
    } on StateError {
      // Expected: API_BASE_URL and APP_NAME are not defined in a test run.
    }
  }
  PackageInfo.setMockInitialValues(
    appName: 'App Starter',
    packageName: 'com.example.app_starter',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  await tester.runAsync(AppConstants.initialize);
}

/// Answers the `sms_autofill` channel the OTP page listens on.
void fakeSmsAutofill(WidgetTester tester) {
  const channel = MethodChannel('sms_autofill');
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (_) async => null);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

/// Starts each render with an empty service locator and empties it afterwards.
Future<void> useEmptyGetIt() async {
  await getIt.reset();
  addTearDown(getIt.reset);
}

// ── Auth ─────────────────────────────────────────────────────────────────────

class _FakeLogout with _Unstubbed implements LogoutUseCase {}

class _FakeGetCurrentUser with _Unstubbed implements GetCurrentUserUseCase {}

class _FakeRefresh with _Unstubbed implements RefreshCurrentUserUseCase {}

class _FakeAuthRepository with _Unstubbed implements AuthRepository {}

class _FakeRequestOtp with _Unstubbed implements RequestOtpUseCase {}

class _FakeOtpLogin with _Unstubbed implements OtpLoginUseCase {}

/// An [AuthCubit] parked in [seed]. It never calls the network.
class PreviewAuthCubit extends AuthCubit {
  PreviewAuthCubit(AuthState seed)
      : super(
          logoutUseCase: _FakeLogout(),
          getCurrentUserUseCase: _FakeGetCurrentUser(),
          refreshCurrentUserUseCase: _FakeRefresh(),
          authRepository: _FakeAuthRepository(),
          syncUserTokenUseCase: SyncUserTokenUseCase(PreviewNotificationRepo()),
          invalidateDeviceUseCase:
              InvalidateDeviceUseCase(PreviewNotificationRepo()),
          logger: Logger(level: Level.off),
          onLogout: () {},
        ) {
    safeEmit(seed);
  }

  @override
  Future<void> checkAuthStatus({bool isFirstLogin = false}) async {}

  @override
  Future<bool> refreshCurrentUser() async => false;
}

/// A [PhoneAuthCubit] parked in [seed]. Requests do nothing.
class PreviewPhoneAuthCubit extends PhoneAuthCubit {
  PreviewPhoneAuthCubit(PhoneAuthState seed)
      : super(
          requestOtpUseCase: _FakeRequestOtp(),
          otpLoginUseCase: _FakeOtpLogin(),
          onAuthenticated: (_) {},
        ) {
    safeEmit(seed);
  }

  @override
  Future<void> requestOtp(String phone) async {}

  @override
  Future<void> resendOtp(String phone) async {}

  @override
  Future<void> verifyOtp({required String phone, required String otp}) async {}
}

// ── Notifications ────────────────────────────────────────────────────────────

/// How [PreviewNotificationRepo] answers the inbox request.
enum InboxAnswer { messages, hang, fail }

class PreviewNotificationRepo
    with _Unstubbed
    implements NotificationRepository {
  PreviewNotificationRepo({
    this.inbox = const [],
    this.answer = InboxAnswer.messages,
    this.permissionEnabled = true,
    this.unread = 0,
  });

  final List<NotificationMessage> inbox;
  final InboxAnswer answer;
  final bool permissionEnabled;
  final int unread;

  @override
  Future<List<NotificationMessage>> getInboxMessages({int page = 1}) {
    switch (answer) {
      case InboxAnswer.messages:
        return Future.value(inbox);
      case InboxAnswer.hang:
        return Completer<List<NotificationMessage>>().future;
      case InboxAnswer.fail:
        return Future.error(Exception('inbox unavailable'));
    }
  }

  @override
  Future<bool> isNotificationPermissionEnabled() async => permissionEnabled;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<int> getUnreadCount() async => unread;

  @override
  Future<bool> markAsRead(int notificationId) async => true;

  @override
  Future<bool> markAllAsRead() async => true;

  @override
  Future<void> syncUserToken({required String trigger}) async {}

  @override
  Future<void> invalidateDevice() async {}

  @override
  Future<void> resetDeviceToken() async {}
}

/// A real [NotificationCubit] over [repo], starting in [seed]. The inbox page
/// refreshes it on open, so the repo decides what ends up on screen.
NotificationCubit previewNotificationCubit(
  PreviewNotificationRepo repo, {
  NotificationState seed = const NotificationInitial(),
}) {
  final cubit = NotificationCubit(
    getNotificationInboxMessagesUseCase:
        GetNotificationInboxMessagesUseCase(repo),
    getNotificationUnreadCountUseCase: GetNotificationUnreadCountUseCase(repo),
    isNotificationPermissionEnabledUseCase:
        IsNotificationPermissionEnabledUseCase(repo),
    markNotificationAsReadUseCase: MarkNotificationAsReadUseCase(repo),
    markAllNotificationsAsReadUseCase: MarkAllNotificationsAsReadUseCase(repo),
    eventBus: AppEventBus(),
    logger: Logger(level: Level.off),
  );
  cubit.safeEmit(seed);
  addTearDown(cubit.close);
  return cubit;
}

/// Registers [cubit] where `NotificationsPage` looks it up.
void registerNotificationCubit(NotificationCubit cubit) {
  getIt.registerSingleton<NotificationCubit>(cubit);
}

// ── Settings and profile ─────────────────────────────────────────────────────

/// A [SettingsCubit] parked in [seed]: no permission or storage lookups.
class PreviewSettingsCubit extends SettingsCubit {
  PreviewSettingsCubit(SettingsState seed)
      : super(
          invalidateDeviceUseCase:
              InvalidateDeviceUseCase(PreviewNotificationRepo()),
          syncUserTokenUseCase: SyncUserTokenUseCase(PreviewNotificationRepo()),
        ) {
    safeEmit(seed);
  }

  @override
  Future<void> checkNotificationStatus() async {}
}

/// A language service fixed to [fixed], so the segmented control shows it
/// without writing to preferences.
class PreviewLanguageService extends LanguageService {
  PreviewLanguageService(this.fixed);

  final Locale fixed;

  @override
  Locale get locale => fixed;

  @override
  Future<void> setLocale(Locale locale) async {}
}

class _FakeLegalRepo with _Unstubbed implements LegalDocumentsRepository {
  _FakeLegalRepo(this.documents);

  final List<LegalDocument> documents;

  @override
  Future<Either<Failure, List<LegalDocument>>> getLegalDocuments() async =>
      Right(documents);
}

class _FakeCloseAccountRepo with _Unstubbed implements CloseAccountRepository {
  @override
  Future<Either<Failure, void>> submitFeedbackAndClose(String message) async =>
      const Right(null);
}

/// Registers what `ProfilePage` and `SettingsPage` pull from the locator.
void registerProfileAndSettingsFakes({
  required Locale language,
  required List<LegalDocument> legalDocuments,
}) {
  getIt.registerFactory<LegalDocumentsCubit>(
    () => LegalDocumentsCubit(
      getLegalDocumentsUseCase:
          GetLegalDocumentsUseCase(_FakeLegalRepo(legalDocuments)),
    ),
  );
  getIt.registerFactory<SettingsCubit>(
    () => PreviewSettingsCubit(
      const SettingsLoaded(notificationsEnabled: true),
    ),
  );
  getIt.registerFactory<DeleteAccountCubit>(
    () => DeleteAccountCubit(
      closeAccountUseCase: CloseAccountUseCase(_FakeCloseAccountRepo()),
    ),
  );
  getIt.registerSingleton<LanguageService>(PreviewLanguageService(language));
}
