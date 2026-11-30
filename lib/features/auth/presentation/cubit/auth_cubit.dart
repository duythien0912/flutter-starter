import 'dart:async';

import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/features/auth/domain/usecases/refresh_current_user.dart';
import 'package:app_starter/shared/cubits/safe_cubit.dart';
import 'package:app_starter/shared/domain/entities/user.dart';
import '../../../../core/services/remote_config_service.dart';
import '../../../../core/services/sentry_config.dart';
import '../../../../core/services/sentry_identifier_service.dart';
import 'auth_state.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../../notification/domain/usecases/sync_user_token_usecase.dart';
import '../../../notification/domain/usecases/invalidate_device_usecase.dart';
import '../../../analytics/domain/constants/analytics_events.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';

class AuthCubit extends SafeCubit<AuthState> {
  final LogoutUseCase logoutUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;
  final RefreshCurrentUserUseCase refreshCurrentUserUseCase;
  final AuthRepository authRepository;
  final SyncUserTokenUseCase syncUserTokenUseCase;
  final InvalidateDeviceUseCase invalidateDeviceUseCase;
  final Logger logger;
  final void Function() onLogout;

  /// Receives the `userId` custom signal. Null (tests) skips the sync.
  final RemoteConfigService? remoteConfigService;

  /// Whether the user left push on in Settings.
  final Future<bool> Function() isNotificationOptedIn;

  AuthCubit({
    required this.logoutUseCase,
    required this.getCurrentUserUseCase,
    required this.refreshCurrentUserUseCase,
    required this.authRepository,
    required this.syncUserTokenUseCase,
    required this.invalidateDeviceUseCase,
    required this.logger,
    required this.onLogout,
    this.remoteConfigService,
    this.isNotificationOptedIn = SettingsCubit.isNotificationOptedIn,
  }) : super(const AuthInitial());

  /// Check if user is already logged in on app startup
  Future<void> checkAuthStatus({bool isFirstLogin = false}) async {
    safeEmit(const AuthLoading());

    final user = await getCurrentUserUseCase();
    if (user != null) {
      safeEmit(AuthAuthenticated(user, isFirstLogin: isFirstLogin));
      unawaited(_syncAuthenticated(user, isFirstLogin: isFirstLogin));
    } else {
      safeEmit(const AuthUnauthenticated());
      unawaited(
        _syncLoggedOut(message: 'No authenticated user found during startup'),
      );
    }
  }

  /// Logout current user
  Future<void> logout() async {
    safeEmit(const AuthLoading());

    // Invalidate device FCM token on server
    try {
      await invalidateDeviceUseCase();
      unawaited(AppBadgePlus.updateBadge(0));
    } catch (e, s) {
      logger.e('[AuthCubit] Failed to invalidate device token.',
          error: e, stackTrace: s);
      // The server still sends this user's pushes to the device: rotate the token.
      unawaited(_resetDevicePush());
    }

    final result = await logoutUseCase();

    // The user asked to sign out: reset app state even if clearing storage failed.
    result.fold(
      (failure) => logger.w('[AuthCubit] logout failed: ${failure.message}'),
      (_) {},
    );
    onLogout();
    safeEmit(const AuthUnauthenticated());
    unawaited(_syncLoggedOut());
  }

  /// Force logout state (used when token refresh fails in network layer)
  void forceLogout() {
    onLogout();
    unawaited(_resetDevicePush());
    safeEmit(const AuthUnauthenticated());
    unawaited(
      _syncLoggedOut(
        message: 'User forced logout (token expired)',
      ),
    );
  }

  // The session is already gone, so /me/devices/invalidate can't run: rotate
  // the FCM token instead, so the server's binding to this user stops delivering.
  Future<void> _resetDevicePush() async {
    try {
      await invalidateDeviceUseCase.withoutServer();
    } catch (e, s) {
      logger.e('[AuthCubit] Failed to delete FCM token.',
          error: e, stackTrace: s);
    }
    try {
      await AppBadgePlus.updateBadge(0);
    } catch (e, s) {
      logger.e('[AuthCubit] Failed to reset badge.', error: e, stackTrace: s);
    }
  }

  /// Emit an [AuthAuthenticated] state from an external cubit (e.g. PhoneAuthCubit)
  void emitAuthenticated(AuthAuthenticated authState) {
    safeEmit(authState);
    unawaited(
      _syncAuthenticated(
        authState.user,
        isFirstLogin: authState.isFirstLogin,
      ),
    );
  }

  /// Refresh current user data from backend
  /// Returns whether the user was re-fetched. A failure keeps the session
  /// (a real 401 is handled by the network layer's forceLogout).
  Future<bool> refreshCurrentUser() async {
    if (state is! AuthAuthenticated) return false;

    final result = await refreshCurrentUserUseCase();
    // Logged out while the call ran: don't bring the old session back.
    if (state is! AuthAuthenticated) return false;

    return result.fold(
      (failure) {
        logger.w('[AuthCubit] refreshCurrentUser failed: ${failure.message}');
        return false;
      },
      (user) {
        safeEmit(AuthAuthenticated(user));
        unawaited(_syncAuthenticated(user));
        return true;
      },
    );
  }

  /// Best-effort side effects for authenticated state
  Future<void> _syncAuthenticated(
    User user, {
    bool isFirstLogin = false,
  }) async {
    // Sync Sentry user context
    try {
      await SentryConfig.setUser(
        userId: user.externalId ?? 'unknown',
      );

      final sentryId = await SentryIdentifierService.instance
          .getCachedIdentifier(user.externalId ?? 'unknown');
      SentryConfig.addBreadcrumb(
        'User logged in',
        category: 'auth',
        data: {'sentry_id': sentryId ?? 'unknown'},
      );
    } catch (e, s) {
      logger.e('[AuthCubit] Failed to sync auth context to Sentry.',
          error: e, stackTrace: s);
    }

    // Sync Firebase Analytics user context
    try {
      final fbAnalytics = FirebaseAnalytics.instance;
      unawaited(fbAnalytics.setUserId(id: user.externalId));
    } catch (e, s) {
      logger.e(
        '[AuthCubit] Failed to sync Firebase Analytics auth context.',
        error: e,
        stackTrace: s,
      );
    }

    // Lets Remote Config conditions target this user.
    unawaited(_syncRemoteConfigUserId(user.userId));

    // Sync notification service
    try {
      if (!await isNotificationOptedIn()) return;
      await syncUserTokenUseCase(
        trigger: AnalyticsNotificationTriggers.login,
      );
    } catch (e, s) {
      logger.e(
        '[AuthCubit] Failed to sync authenticated user to notification service.',
        error: e,
        stackTrace: s,
      );
    }
  }

  String? _remoteConfigUserId;
  bool _remoteConfigUserIdSynced = false;

  Future<void> _syncRemoteConfigUserId(String? userId) async {
    if (_remoteConfigUserIdSynced && _remoteConfigUserId == userId) return;
    _remoteConfigUserIdSynced = true;
    _remoteConfigUserId = userId;
    final remoteConfig = remoteConfigService;
    if (remoteConfig == null) return;
    try {
      // Through the service, so what this fetch activates reaches onActivated.
      await remoteConfig.setUserSignal(userId);
    } catch (e, s) {
      logger.e(
        '[AuthCubit] Failed to sync the Remote Config userId signal.',
        error: e,
        stackTrace: s,
      );
    }
  }

  /// Best-effort side effects for unauthenticated state
  Future<void> _syncLoggedOut({
    String message = 'User logged out',
  }) async {
    // Sync Sentry user context
    try {
      SentryConfig.clearUser();
      SentryConfig.addBreadcrumb(
        message,
        category: 'auth',
      );
    } catch (e, s) {
      logger.e('[AuthCubit] Failed to clear Sentry auth context.',
          error: e, stackTrace: s);
    }

    // Sync Firebase Analytics user context
    try {
      final ffbAnalytics = FirebaseAnalytics.instance;
      unawaited(ffbAnalytics.setUserId(id: null));
    } catch (e, s) {
      logger.e(
        '[AuthCubit] Failed to clear Firebase Analytics auth context.',
        error: e,
        stackTrace: s,
      );
    }

    unawaited(_syncRemoteConfigUserId(null));
  }
}
