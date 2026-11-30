import 'package:app_starter/core/error/exceptions.dart';
import 'package:app_starter/core/network/core_network_client.dart';
import 'package:app_starter/features/settings/data/datasources/close_account_remote_datasource.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every POST with [status] and [body], like the real client does for a
/// 4xx (it returns the response instead of throwing).
class _FakeNetworkClient implements CoreNetworkClient {
  _FakeNetworkClient(this.status, this.body);

  final int status;
  final Object? body;

  @override
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    bool retryOnUnauthorized = true,
  }) async {
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: status,
      data: body as T?,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

CloseAccountRemoteDataSourceImpl _dataSource(int status, Object? body) =>
    CloseAccountRemoteDataSourceImpl(
      networkClient: _FakeNetworkClient(status, body),
    );

void main() {
  group('Given the server answers 400 to the close-account call,', () {
    test('when the account is closed, then it throws a ServerException.',
        () async {
      final dataSource = _dataSource(400, {'message': 'Cannot close'});

      await expectLater(
        dataSource.closeAccount(),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('Given the server answers 403 to the close-account call,', () {
    test('when the account is closed, then it throws a ServerException.',
        () async {
      final dataSource = _dataSource(403, null);

      await expectLater(
        dataSource.closeAccount(),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('Given the server answers 400 to the feedback call,', () {
    test('when the feedback is submitted, then it throws a ServerException.',
        () async {
      final dataSource = _dataSource(400, {'message': 'Too long'});

      await expectLater(
        dataSource.submitFeedback('bye'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('Given the server answers 200 to the close-account call,', () {
    test('when the account is closed, then it completes without error.',
        () async {
      final dataSource = _dataSource(200, {'message': 'ok'});

      await expectLater(dataSource.closeAccount(), completes);
    });
  });
}
