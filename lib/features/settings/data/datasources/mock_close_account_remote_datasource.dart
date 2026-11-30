import 'close_account_remote_datasource.dart';

class MockCloseAccountRemoteDataSource implements CloseAccountRemoteDataSource {
  const MockCloseAccountRemoteDataSource();

  @override
  Future<void> submitFeedback(String message) async {}

  @override
  Future<void> closeAccount() async {}
}
