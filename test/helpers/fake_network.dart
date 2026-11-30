import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_starter/core/network/core_network_client.dart';
import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';

import 'fixtures.dart';

typedef FakeHandler = FutureOr<ResponseBody> Function(RequestOptions options);

/// A Dio adapter that answers from a route table instead of the network.
///
/// ```dart
/// final adapter = FakeHttpClientAdapter()
///   ..onFixture('GET', '/items', 'items.json')
///   ..onJson('POST', '/items', {'message': 'Name is required'}, status: 400);
/// final client = buildFakeNetworkClient(adapter);
/// ```
///
/// A request with no route gets a 404, so a missing stub is loud.
///
/// Connection errors are retried by [CoreNetworkClient] with 1, 2 and 4 second
/// delays, so test those inside `fakeAsync`, not with real time.
class FakeHttpClientAdapter implements HttpClientAdapter {
  final _routes = <String, FakeHandler>{};

  /// Every request received, oldest first.
  final requests = <RequestOptions>[];

  void on(String method, String path, FakeHandler handler) {
    _routes['${method.toUpperCase()} $path'] = handler;
  }

  void onJson(String method, String path, Object? body, {int status = 200}) {
    on(method, path, (_) => jsonBody(body, status: status));
  }

  void onFixture(String method, String path, String fixture,
      {int status = 200}) {
    on(method, path, (_) => jsonBody(readFixtureJson(fixture), status: status));
  }

  static ResponseBody jsonBody(Object? body, {int status = 200}) {
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final handler = _routes['${options.method} ${options.path}'];
    if (handler == null) {
      return jsonBody({'message': 'No fake route'}, status: 404);
    }
    return await handler(options);
  }

  @override
  void close({bool force = false}) {}
}

/// A [CoreNetworkClient] wired to [adapter], with an in-memory cache. Pass
/// [CoreNetworkClient.acceptsStatus] as [validateStatus] to get the app's own
/// rule, where 4xx bodies arrive as responses.
CoreNetworkClient buildFakeNetworkClient(
  FakeHttpClientAdapter adapter, {
  Future<String?> Function()? onGetToken,
  Future<String> Function()? onRefreshToken,
  Future<void> Function()? onUnauthorized,
  ValidateStatus? validateStatus,
}) {
  final dio = Dio(
    BaseOptions(baseUrl: 'https://api.test', validateStatus: validateStatus),
  )..httpClientAdapter = adapter;
  return CoreNetworkClient.test(
    dio: dio,
    cacheOptions: CacheOptions(store: MemCacheStore()),
    onGetToken: onGetToken,
    onRefreshToken: onRefreshToken,
    onUnauthorized: onUnauthorized,
  );
}
