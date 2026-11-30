import '../../domain/constants/notification_constants.dart';
import '../../domain/entities/notification_message.dart';
import 'notification_datasource.dart';

/// In-memory inbox for running the app without a backend.
class MockNotificationDatasource implements NotificationDatasource {
  MockNotificationDatasource({DateTime? now, int count = 25})
      : _messages = _seed(now ?? DateTime.now(), count);

  final List<NotificationMessage> _messages;

  static List<NotificationMessage> _seed(DateTime now, int count) {
    return List<NotificationMessage>.generate(count, (int i) {
      final int id = count - i;
      return NotificationMessage(
        id: id,
        channel: 'push',
        subject: 'Notification $id',
        body: 'This is the body of mock notification $id.',
        status: i < 3 ? MessageStatus.sent : MessageStatus.read,
        metadata: <String, dynamic>{
          if (i == 0) 'deeplink': 'appstarter://settings',
          if (i == 1) 'deeplink': 'appstarter://profile',
        },
        createdAt: now.subtract(Duration(hours: i)),
      );
    });
  }

  @override
  Future<bool> initialize() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> isNotificationPermissionEnabled() async => true;

  @override
  Future<void> syncUserToken({required String trigger}) async {}

  @override
  Future<void> invalidateDevice() async {}

  @override
  Future<void> resetDeviceToken() async {}

  @override
  Future<List<NotificationMessage>> getInboxMessages({int page = 1}) async {
    const int size = NotificationConstants.pageSize;
    final int start = (page - 1) * size;
    if (start >= _messages.length) return const <NotificationMessage>[];
    final int end =
        start + size > _messages.length ? _messages.length : start + size;
    return List<NotificationMessage>.unmodifiable(
        _messages.sublist(start, end));
  }

  @override
  Future<int> getUnreadCount() async =>
      _messages.where((NotificationMessage m) => !m.isRead).length;

  @override
  Future<bool> markAsRead(int notificationId) async {
    final int index =
        _messages.indexWhere((NotificationMessage m) => m.id == notificationId);
    if (index < 0) return false;
    _messages[index] = _messages[index].copyWith(status: MessageStatus.read);
    return true;
  }

  @override
  Future<bool> markAllAsRead() async {
    for (int i = 0; i < _messages.length; i++) {
      _messages[i] = _messages[i].copyWith(status: MessageStatus.read);
    }
    return true;
  }
}
