import 'dart:async';

import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_starter/shared/cubits/safe_cubit.dart';

import '../../../notification/domain/usecases/invalidate_device_usecase.dart';
import '../../../notification/domain/usecases/sync_user_token_usecase.dart';
import 'settings_state.dart';

class SettingsCubit extends SafeCubit<SettingsState> {
  SettingsCubit({
    required InvalidateDeviceUseCase invalidateDeviceUseCase,
    required SyncUserTokenUseCase syncUserTokenUseCase,
  })  : _invalidateDeviceUseCase = invalidateDeviceUseCase,
        _syncUserTokenUseCase = syncUserTokenUseCase,
        super(const SettingsInitial());

  final InvalidateDeviceUseCase _invalidateDeviceUseCase;
  final SyncUserTokenUseCase _syncUserTokenUseCase;

  /// Sequential queue to prevent concurrent async operations.
  Future<void> _queue = Future.value();

  /// Enqueues an async operation so that calls execute sequentially.
  Future<void> _sequential(Future<void> Function() task) {
    _queue = _queue
        .catchError((_) {}) // keep the queue usable after a failure
        .then((_) => task());
    return _queue;
  }

  /// Tracks previous permission state to detect changes on app resume.
  bool? _previousPermissionGranted;

  static const _notificationOptInKey = 'notification_opt_in';
  static const _toggleTrigger = 'settings_toggle';

  /// Whether notifications are opted-in locally. Used by external callers
  /// (e.g. app lifecycle) to decide whether to sync token on resume.
  static Future<bool> isNotificationOptedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notificationOptInKey) ?? true;
  }

  /// Check the current notification status.
  /// Notifications are considered enabled only when BOTH OS permission is
  /// granted AND the user has not opted out at the app level.
  ///
  /// When permission changes (e.g. user returns from OS settings), this also
  /// syncs with the API accordingly.
  Future<void> checkNotificationStatus() => _sequential(
        _checkNotificationStatus,
      );

  Future<void> _checkNotificationStatus() async {
    try {
      final status = await Permission.notification.status;
      final prefs = await SharedPreferences.getInstance();
      final optedIn = await isNotificationOptedIn();
      final permissionGranted = status.isGranted;

      // Determine previous permission state from current cubit state
      final previousPermissionGranted = _previousPermissionGranted;
      _previousPermissionGranted = permissionGranted;

      final enabled = permissionGranted && optedIn;

      safeEmit(
        SettingsLoaded(
          notificationsEnabled: enabled,
          notificationPermissionGranted: permissionGranted,
        ),
      );

      // If permission state changed, sync with API
      if (previousPermissionGranted != null &&
          previousPermissionGranted != permissionGranted) {
        if (permissionGranted) {
          // Permission just granted — opt back in and sync token
          await prefs.setBool(_notificationOptInKey, true);
          safeEmit(const SettingsLoaded(
            notificationsEnabled: true,
            notificationPermissionGranted: true,
          ));
          await _syncUserTokenUseCase(
            trigger: _toggleTrigger,
          );
        } else {
          // Permission just revoked — invalidate device
          await _invalidateDeviceUseCase();
          await prefs.setBool(_notificationOptInKey, false);
          safeEmit(const SettingsLoaded(
            notificationsEnabled: false,
            notificationPermissionGranted: false,
          ));
        }
      }
    } catch (_) {
      safeEmit(const SettingsLoaded(
        notificationsEnabled: false,
        notificationPermissionGranted: false,
      ));
    }
  }

  /// Opens the OS app settings page so the user can grant notification permission.
  Future<void> openNotificationSettings() async {
    await openAppSettings();
  }

  /// Toggle notification setting with optimistic UI.
  /// 1. Check OS permission first — if not granted, open settings and abort.
  /// 2. Flip toggle visually immediately
  /// 3. Disable toggle (isProcessing) to block duplicate taps
  /// 4. Trigger API call in background
  /// 5a. On success: enable toggle, keep new state
  /// 5b. On failure: revert toggle state + emit error for toast
  Future<void> toggleNotification(bool enable) =>
      _sequential(() => _toggleNotification(enable));

  Future<void> _toggleNotification(bool enable) async {
    // Check OS permission before proceeding
    final status = await Permission.notification.status;
    if (!status.isGranted) {
      safeEmit(const SettingsLoaded(
        notificationsEnabled: false,
        notificationPermissionGranted: false,
      ));
      await openAppSettings();
      return;
    }

    // Optimistic flip + disable toggle
    safeEmit(SettingsLoaded(
      notificationsEnabled: enable,
      isProcessing: true,
      notificationPermissionGranted: true,
    ));

    try {
      if (enable) {
        await _syncUserTokenUseCase(
          trigger: _toggleTrigger,
        );
      } else {
        await _invalidateDeviceUseCase();
      }

      // Persist opt-in/out preference locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_notificationOptInKey, enable);

      // Success — keep new state, re-enable toggle
      safeEmit(SettingsLoaded(
        notificationsEnabled: enable,
        notificationPermissionGranted: true,
      ));
    } catch (_) {
      // Failure — revert toggle state + emit error for toast
      safeEmit(SettingsToggleError(
        notificationsEnabled: !enable,
        notificationPermissionGranted: true,
        message: 'Could not update the notification setting.',
      ));
      // Follow up with a clean SettingsLoaded so BlocBuilder settles
      safeEmit(SettingsLoaded(
        notificationsEnabled: !enable,
        notificationPermissionGranted: true,
      ));
    }
  }
}
