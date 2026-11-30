import '../../../../core/config/environment_config.dart';
import '../entities/notification_message.dart';

abstract class NotificationRepository {
  // ── Lifecycle ──────────────────────────────────────────────────────────────

  /// Initialise the notification SDK using app environment config.
  /// Returns true on success. Safe to call multiple times (idempotent).
  Future<bool> initialize({required EnvironmentConfig config});

  // ── Push ───────────────────────────────────────────────────────────────────

  Future<bool> requestPermission();

  Future<bool> isNotificationPermissionEnabled();

  // ── User lifecycle ─────────────────────────────────────────────────────────

  Future<void> syncUserToken({
    required String trigger,
  });

  /// Invalidate the device FCM token on the server (called on logout).
  Future<void> invalidateDevice();

  /// Drop the device FCM token locally when the server can't be reached.
  Future<void> resetDeviceToken();

  // ── Inbox ──────────────────────────────────────────────────────────────────

  Future<List<NotificationMessage>> getInboxMessages({int page = 1});

  Future<int> getUnreadCount();

  Future<bool> markAsRead(int notificationId);

  Future<bool> markAllAsRead();
}
