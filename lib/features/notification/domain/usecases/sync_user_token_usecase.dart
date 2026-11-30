import '../repositories/notification_repository.dart';

class SyncUserTokenUseCase {
  SyncUserTokenUseCase(this._repository);

  final NotificationRepository _repository;

  Future<void> call({
    required String trigger,
  }) {
    return _repository.syncUserToken(trigger: trigger);
  }
}
