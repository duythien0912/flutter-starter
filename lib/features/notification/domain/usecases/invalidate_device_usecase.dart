import '../repositories/notification_repository.dart';

class InvalidateDeviceUseCase {
  InvalidateDeviceUseCase(this._repository);

  final NotificationRepository _repository;

  Future<void> call() => _repository.invalidateDevice();

  /// For when the session is already gone and the server can't be told.
  Future<void> withoutServer() => _repository.resetDeviceToken();
}
