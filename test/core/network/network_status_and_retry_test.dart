import 'package:app_starter/core/error/exceptions.dart';
import 'package:app_starter/core/network/core_network_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

Response<dynamic> _response(int status, {Object? data}) => Response<dynamic>(
      requestOptions: RequestOptions(path: '/x'),
      statusCode: status,
      data: data,
    );

Object? _thrownBy(void Function() action) {
  try {
    action();
  } catch (e) {
    return e;
  }
  return null;
}

DioException _error(
  String method,
  DioExceptionType type, {
  Map<String, dynamic>? extra,
}) =>
    DioException(
      requestOptions:
          RequestOptions(path: '/x', method: method, extra: extra ?? {}),
      type: type,
    );

void main() {
  group('Given a 200 response,', () {
    test('when ensureSuccess runs, then nothing is thrown.', () {
      expect(_thrownBy(() => CoreNetworkClient.ensureSuccess(_response(200))),
          isNull);
    });
  });

  group('Given a 204 response,', () {
    test('when ensureSuccess runs, then nothing is thrown.', () {
      expect(_thrownBy(() => CoreNetworkClient.ensureSuccess(_response(204))),
          isNull);
    });
  });

  group('Given a 401 response with a message,', () {
    test('when ensureSuccess runs, then it throws an UnauthorizedException.',
        () {
      final thrown = _thrownBy(() => CoreNetworkClient.ensureSuccess(
          _response(401, data: {'message': 'expired'})));

      expect(thrown, isA<UnauthorizedException>());
    });
  });

  group('Given a 400 response with a message,', () {
    test('when ensureSuccess runs, then it throws a ServerException with that '
        'message.', () {
      final thrown = _thrownBy(() => CoreNetworkClient.ensureSuccess(
          _response(400, data: {'message': 'Phone is invalid'})));

      expect((thrown as ServerException).message, 'Phone is invalid');
    });

    test('when ensureSuccess runs, then the exception carries status 400.',
        () {
      final thrown = _thrownBy(() => CoreNetworkClient.ensureSuccess(
          _response(400, data: {'message': 'Phone is invalid'})));

      expect((thrown as ServerException).statusCode, 400);
    });
  });

  group('Given a 403 response without a body,', () {
    test('when ensureSuccess runs, then it throws "Request failed (403)".',
        () {
      final thrown =
          _thrownBy(() => CoreNetworkClient.ensureSuccess(_response(403)));

      expect((thrown as ServerException).message, 'Request failed (403)');
    });
  });

  group('Given a GET request that hit a connection timeout,', () {
    test('when the retry check runs, then it is retried.', () {
      final error = _error('GET', DioExceptionType.connectionTimeout);

      expect(RetryInterceptor.shouldRetry(error), isTrue);
    });
  });

  group('Given a POST request that hit a connection timeout,', () {
    test('when the retry check runs, then it is not retried.', () {
      final error = _error('POST', DioExceptionType.connectionTimeout);

      expect(RetryInterceptor.shouldRetry(error), isFalse);
    });
  });

  group('Given a GET request that opted out of retries,', () {
    test('when the retry check runs, then it is not retried.', () {
      final error = _error(
        'GET',
        DioExceptionType.connectionTimeout,
        extra: {RetryInterceptor.noRetryKey: true},
      );

      expect(RetryInterceptor.shouldRetry(error), isFalse);
    });
  });
}
