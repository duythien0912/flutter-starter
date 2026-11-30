import 'package:app_starter/core/error/exceptions.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:app_starter/features/auth/data/models/auth_tokens_model.dart';
import 'package:app_starter/features/auth/data/refresh_access_token.dart';
import 'package:app_starter/features/auth/domain/entities/auth_tokens.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/shared/domain/entities/user.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

mixin _Unstubbed {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

class _FakeRepository with _Unstubbed implements AuthRepository {
  _FakeRepository(this.result);

  final Either<Failure, AuthTokens> result;
  final refreshedWith = <String>[];

  @override
  Future<User?> getCurrentUser() async => const User(userId: 'u1');

  @override
  Future<Either<Failure, AuthTokens>> refreshToken(String refreshToken) async {
    refreshedWith.add(refreshToken);
    return result;
  }
}

class _FakeLocal with _Unstubbed implements AuthLocalDataSource {
  _FakeLocal(this.tokens);

  final AuthTokensModel? tokens;

  @override
  Future<AuthTokensModel?> getTokens() async => tokens;
}

final _saved = AuthTokensModel(accessToken: 'old', refreshToken: 'refresh-1');

void main() {
  group('Given the refresh call fails because the device is offline,', () {
    test('when the access token is refreshed, then NetworkException is thrown.',
        () async {
      final repository = _FakeRepository(const Left(NetworkFailure('offline')));

      await expectLater(
        refreshAccessToken(repository, _FakeLocal(_saved)),
        throwsA(isA<NetworkException>()),
      );
    });
  });

  group('Given the refresh call fails with a server error,', () {
    test('when the access token is refreshed, then ServerException is thrown.',
        () async {
      final repository = _FakeRepository(const Left(ServerFailure('down')));

      await expectLater(
        refreshAccessToken(repository, _FakeLocal(_saved)),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('Given the server rejects the refresh token,', () {
    test(
        'when the access token is refreshed, '
        'then UnauthorizedException is thrown.', () async {
      final repository = _FakeRepository(const Left(AuthFailure('revoked')));

      await expectLater(
        refreshAccessToken(repository, _FakeLocal(_saved)),
        throwsA(isA<UnauthorizedException>()),
      );
    });
  });

  group('Given the saved refresh token is empty,', () {
    test(
        'when the access token is refreshed, '
        'then UnauthorizedException is thrown without calling the server.',
        () async {
      final repository = _FakeRepository(
        const Right(AuthTokens(accessToken: 'new', refreshToken: 'r')),
      );
      final local =
          _FakeLocal(AuthTokensModel(accessToken: 'old', refreshToken: ''));

      await expectLater(
        refreshAccessToken(repository, local),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(repository.refreshedWith, isEmpty);
    });
  });

  group('Given the refresh call succeeds,', () {
    test('when the access token is refreshed, then the new one is returned.',
        () async {
      final repository = _FakeRepository(
        const Right(AuthTokens(accessToken: 'new', refreshToken: 'r')),
      );

      final token = await refreshAccessToken(repository, _FakeLocal(_saved));

      expect(token, 'new');
      expect(repository.refreshedWith, ['refresh-1']);
    });
  });
}
