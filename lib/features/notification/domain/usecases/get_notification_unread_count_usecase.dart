import '../repositories/notification_repository.dart';

class GetNotificationUnreadCountUseCase {
  GetNotificationUnreadCountUseCase(this._repository);

  final NotificationRepository _repository;

  Future<int> call() {
    return _repository.getUnreadCount();
  }
}
