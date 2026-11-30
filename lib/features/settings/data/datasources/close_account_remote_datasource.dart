import '../../../../core/error/exceptions.dart';
import '../../../../core/network/core_network_client.dart';

/// Remote data source for the close-account API calls.
abstract class CloseAccountRemoteDataSource {
  /// POST /feedbacks — submit the user's closure feedback.
  Future<void> submitFeedback(String message);

  /// POST /accounts/close — close the user's account.
  Future<void> closeAccount();
}

class CloseAccountRemoteDataSourceImpl implements CloseAccountRemoteDataSource {
  final CoreNetworkClient networkClient;

  const CloseAccountRemoteDataSourceImpl({required this.networkClient});

  @override
  Future<void> submitFeedback(String message) async {
    try {
      final response = await networkClient.post(
        '/feedbacks',
        data: {
          'message': message,
          'type': 'closure_feedback',
        },
      );
      CoreNetworkClient.ensureSuccess(response);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException('Failed to submit feedback: $e');
    }
  }

  @override
  Future<void> closeAccount() async {
    try {
      final response = await networkClient.post('/accounts/close');
      CoreNetworkClient.ensureSuccess(response);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException('Failed to close account: $e');
    }
  }
}
