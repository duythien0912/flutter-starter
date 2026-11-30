import 'dart:async';

import 'package:app_starter/core/error/exceptions.dart';
import 'package:app_starter/core/network/core_network_client.dart';
import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart'
    show CachePolicy;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_network.dart';

/// `/me` answers 200 only for [validToken]; any other token gets 401.
class _Server {
  _Server(this.adapter) {
    adapter.on('GET', '/me', (options) {
      final token = options.headers['Authorization'];
      return token == validToken
          ? FakeHttpClientAdapter.jsonBody({'data': 'ok'})
          : FakeHttpClientAdapter.jsonBody({'message': 'expired'}, status: 401);
    });
    adapter.onJson('GET', '/forbidden', {'message': 'no access'}, status: 403);
  }

  final FakeHttpClientAdapter adapter;
  String validToken = 'new-token';
}

class _Session {
  String? storedToken = 'old-token';
  int refreshCalls = 0;
  int logouts = 0;
  Future<String> Function() refresh = () async => 'new-token';
}

CoreNetworkClient _client(FakeHttpClientAdapter adapter, _Session session) {
  return buildFakeNetworkClient(
    adapter,
    onGetToken: () async => session.storedToken,
    onRefreshToken: () async {
      session.refreshCalls++;
      final token = await session.refresh();
      session.storedToken = token;
      return token;
    },
    // Like the app's logout, the stored token is cleared only after an await.
    onUnauthorized: () async {
      session.logouts++;
      await pumpEventQueue();
      session.storedToken = null;
    },
    validateStatus: CoreNetworkClient.acceptsStatus,
  );
}

Future<Response<dynamic>> _getMe(CoreNetworkClient client) =>
    client.get('/me', cachePolicy: CachePolicy.noCache);

void main() {
  late FakeHttpClientAdapter adapter;
  late _Server server;
  late _Session session;
  late CoreNetworkClient client;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    server = _Server(adapter);
    session = _Session();
    client = _client(adapter, session);
  });

  group('Given the stored access token has expired,', () {
    test(
        'when a request gets 401, '
        'then the token is refreshed once and the request succeeds.', () async {
      final response = await _getMe(client);

      expect(response.data, {'data': 'ok'});
      expect(session.refreshCalls, 1);
      expect(session.logouts, 0);
    });

    test(
        'when two requests get 401 at the same time, '
        'then both succeed after a single refresh.', () async {
      final gate = Completer<void>();
      session.refresh = () async {
        await gate.future;
        return 'new-token';
      };

      final first = _getMe(client);
      final second = _getMe(client);
      await pumpEventQueue();
      gate.complete();

      final responses = await Future.wait([first, second]);
      expect(responses.map((r) => r.data), [
        {'data': 'ok'},
        {'data': 'ok'},
      ]);
      expect(session.refreshCalls, 1);
    });
  });

  group('Given another request already refreshed the token,', () {
    test(
        'when a request sent with the old token gets 401, '
        'then it is retried with the stored token without a new refresh.',
        () async {
      adapter.on('GET', '/slow', (options) {
        session.storedToken = 'new-token';
        return options.headers['Authorization'] == 'new-token'
            ? FakeHttpClientAdapter.jsonBody({'data': 'slow'})
            : FakeHttpClientAdapter.jsonBody({}, status: 401);
      });

      final response =
          await client.get('/slow', cachePolicy: CachePolicy.noCache);

      expect(response.data, {'data': 'slow'});
      expect(session.refreshCalls, 0);
    });
  });

  group('Given a refreshed retry is still in flight,', () {
    test(
        'when another request sent with the old token gets 401, '
        'then both requests complete.', () async {
      final secondUnauthorized = Completer<void>();
      final retryHeld = Completer<void>();
      var oldTokenRequests = 0;
      adapter.on('GET', '/me', (options) async {
        if (options.headers['Authorization'] == 'new-token') {
          if (!retryHeld.isCompleted) await retryHeld.future;
          return FakeHttpClientAdapter.jsonBody({'data': 'ok'});
        }
        oldTokenRequests++;
        if (oldTokenRequests == 2) await secondUnauthorized.future;
        return FakeHttpClientAdapter.jsonBody({}, status: 401);
      });

      final first = _getMe(client);
      final second = _getMe(client);
      await pumpEventQueue();
      secondUnauthorized.complete();
      await pumpEventQueue();
      retryHeld.complete();

      final responses = await Future.wait([first, second])
          .timeout(const Duration(seconds: 5));
      expect(responses.map((r) => r.statusCode), [200, 200]);
    });
  });

  group('Given the device goes offline during the refresh,', () {
    test(
        'when a request gets 401, '
        'then it fails with NetworkException and the session is kept.',
        () async {
      session.refresh = () async => throw NetworkException('offline');

      await expectLater(_getMe(client), throwsA(isA<NetworkException>()));
      expect(session.logouts, 0);
    });
  });

  group('Given the refresh endpoint returns a server error,', () {
    test(
        'when a request gets 401, '
        'then it fails with ServerException and the session is kept.',
        () async {
      session.refresh = () async => throw ServerException('down');

      await expectLater(_getMe(client), throwsA(isA<ServerException>()));
      expect(session.logouts, 0);
    });
  });

  group('Given the refresh token is rejected,', () {
    test(
        'when two requests get 401 at the same time, '
        'then both fail with UnauthorizedException and logout runs once.',
        () async {
      session.refresh = () async => throw UnauthorizedException('revoked');

      final results = await Future.wait([
        _getMe(client).then<Object>((r) => r, onError: (Object e) => e),
        _getMe(client).then<Object>((r) => r, onError: (Object e) => e),
      ]);

      expect(results, everyElement(isA<UnauthorizedException>()));
      expect(session.logouts, 1);
    });
  });

  group('Given the server rejects the refreshed token too,', () {
    test(
        'when a request gets 401, '
        'then it fails with UnauthorizedException instead of hanging.',
        () async {
      server.validToken = 'never';

      await expectLater(
        _getMe(client).timeout(const Duration(seconds: 5)),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(session.refreshCalls, 1);
      expect(session.logouts, 1);
    });
  });

  group('Given the server rejects the refreshed token for every request,', () {
    test(
        'when two requests get 401 at the same time, '
        'then logout runs once.', () async {
      server.validToken = 'never';

      final results = await Future.wait([
        _getMe(client).then<Object>((r) => r, onError: (Object e) => e),
        _getMe(client).then<Object>((r) => r, onError: (Object e) => e),
      ]);

      expect(results, everyElement(isA<UnauthorizedException>()));
      expect(session.logouts, 1);
    });
  });

  group('Given an endpoint answers 403,', () {
    test(
        'when it is requested, '
        'then no refresh or logout happens.', () async {
      final response =
          await client.get('/forbidden', cachePolicy: CachePolicy.noCache);

      expect(response.statusCode, 403);
      expect(session.refreshCalls, 0);
      expect(session.logouts, 0);
    });
  });
}
