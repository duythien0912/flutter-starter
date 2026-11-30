import 'dart:async';
import 'package:app_badge_plus/app_badge_plus.dart';

import '../../../../core/config/environment_config.dart';
import '../../domain/entities/notification_message.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_datasource.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl({
    required NotificationDatasource datasource,
  }) : _datasource = datasource;

  final NotificationDatasource _datasource;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  Future<bool> initialize({required EnvironmentConfig config}) async {
    return _datasource.initialize();
  }

  // ── Push ───────────────────────────────────────────────────────────────────

  @override
  Future<bool> requestPermission() => _datasource.requestPermission();

  @override
  Future<bool> isNotificationPermissionEnabled() =>
      _datasource.isNotificationPermissionEnabled();

  // ── User lifecycle ─────────────────────────────────────────────────────────

  @override
  Future<void> syncUserToken({
    required String trigger,
  }) =>
      _datasource.syncUserToken(trigger: trigger);

  @override
  Future<void> invalidateDevice() => _datasource.invalidateDevice();

  @override
  Future<void> resetDeviceToken() => _datasource.resetDeviceToken();

  // ── Inbox ──────────────────────────────────────────────────────────────────

  @override
  Future<List<NotificationMessage>> getInboxMessages({int page = 1}) =>
      _datasource.getInboxMessages(page: page);

  @override
  Future<int> getUnreadCount() async {
    final count = await _datasource.getUnreadCount();
    try {
      unawaited(AppBadgePlus.updateBadge(count));
    } catch (_) {
      // Ignore badge update errors
    }
    return count;
  }

  @override
  Future<bool> markAsRead(int notificationId) =>
      _datasource.markAsRead(notificationId);

  @override
  Future<bool> markAllAsRead() => _datasource.markAllAsRead();
}
