import '../repositories/notification_repository.dart';

class IsNotificationPermissionEnabledUseCase {
  IsNotificationPermissionEnabledUseCase(this._repository);

  final NotificationRepository _repository;

  Future<bool> call() {
    return _repository.isNotificationPermissionEnabled();
  }
}
