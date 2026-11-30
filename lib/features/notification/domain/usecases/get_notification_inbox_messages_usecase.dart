import '../entities/notification_message.dart';
import '../repositories/notification_repository.dart';

class GetNotificationInboxMessagesUseCase {
  GetNotificationInboxMessagesUseCase(this._repository);

  final NotificationRepository _repository;

  Future<List<NotificationMessage>> call({int page = 1}) {
    return _repository.getInboxMessages(page: page);
  }
}
