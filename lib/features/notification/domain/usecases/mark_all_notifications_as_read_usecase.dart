import '../repositories/notification_repository.dart';

class MarkAllNotificationsAsReadUseCase {
  MarkAllNotificationsAsReadUseCase(this._repository);

  final NotificationRepository _repository;

  Future<bool> call() {
    return _repository.markAllAsRead();
  }
}
