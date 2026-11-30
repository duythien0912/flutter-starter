import '../repositories/notification_repository.dart';

class MarkNotificationAsReadUseCase {
  MarkNotificationAsReadUseCase(this._repository);

  final NotificationRepository _repository;

  Future<bool> call(int notificationId) {
    return _repository.markAsRead(notificationId);
  }
}
