import '../../domain/entities/notification_message.dart';

abstract class NotificationDatasource {
  // ── Lifecycle ──────────────────────────────────────────────────────────────

  /// Initialise the underlying SDK. Returns true on success.
  Future<bool> initialize();

  // ── Push ───────────────────────────────────────────────────────────────────

  Future<bool> requestPermission();

  Future<bool> isNotificationPermissionEnabled();

  // ── User lifecycle ─────────────────────────────────────────────────────────

  Future<void> syncUserToken({required String trigger});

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
