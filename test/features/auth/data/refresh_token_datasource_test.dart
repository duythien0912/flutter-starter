import 'package:app_starter/core/error/exceptions.dart';
import 'package:app_starter/core/network/core_network_client.dart';
import 'package:app_starter/features/auth/data/datasources/otp_auth_remote_datasource.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_network.dart';

const _path = '/auth/mobile/refresh-token';

void main() {
  late FakeHttpClientAdapter adapter;
  late AuthRemoteDataSourceImpl dataSource;

  setUp(() {
    adapter = FakeHttpClientAdapter();
    dataSource = AuthRemoteDataSourceImpl(
      networkClient: buildFakeNetworkClient(
        adapter,
        validateStatus: CoreNetworkClient.acceptsStatus,
      ),
    );
  });

  group('Given the refresh response has no refresh_token,', () {
    test(
        'when the token is refreshed, '
        'then the current refresh token is kept.', () async {
      adapter.onJson('POST', _path, {
        'data': {'access_token': 'access-2'},
      });

      final tokens = await dataSource.refreshToken('refresh-1');

      expect(tokens.accessToken, 'access-2');
      expect(tokens.refreshToken, 'refresh-1');
    });
  });

  group('Given the refresh response rotates the refresh token,', () {
    test(
        'when the token is refreshed, '
        'then the new refresh token is returned.', () async {
      adapter.onJson('POST', _path, {
        'data': {'access_token': 'access-2', 'refresh_token': 'refresh-2'},
      });

      final tokens = await dataSource.refreshToken('refresh-1');

      expect(tokens.refreshToken, 'refresh-2');
    });
  });

  group('Given the refresh endpoint answers 401,', () {
    test(
        'when the token is refreshed, '
        'then UnauthorizedException is thrown.', () async {
      adapter.onJson('POST', _path, {'message': 'revoked'}, status: 401);

      await expectLater(
        dataSource.refreshToken('refresh-1'),
        throwsA(isA<UnauthorizedException>()),
      );
    });
  });

  group('Given the refresh call loses its connection,', () {
    test(
        'when the token is refreshed, '
        'then the call is not replayed and NetworkException is thrown.',
        () async {
      adapter.on(
        'POST',
        _path,
        (options) => throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        ),
      );

      await expectLater(
        dataSource.refreshToken('refresh-1'),
        throwsA(isA<NetworkException>()),
      );
      expect(adapter.requests, hasLength(1));
    });
  });
}
