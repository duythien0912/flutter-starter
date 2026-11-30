import 'package:app_starter/shared/domain/entities/user.dart';
import 'package:app_starter/core/error/exceptions.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:app_starter/features/auth/data/datasources/otp_auth_remote_datasource.dart';
import 'package:app_starter/features/auth/data/models/auth_tokens_model.dart';
import 'package:app_starter/features/auth/data/models/login_response_model.dart';
import 'package:app_starter/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:app_starter/features/auth/domain/entities/auth_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

mixin _Unstubbed {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

AuthTokensModel _tokens(String refresh) =>
    AuthTokensModel(accessToken: 'access-$refresh', refreshToken: refresh);

class _MemoryLocal with _Unstubbed implements AuthLocalDataSource {
  _MemoryLocal(this.tokens);

  AuthTokensModel? tokens;
  UserModel? savedUser;
  int clears = 0;

  @override
  Future<AuthTokensModel?> getTokens() async => tokens;

  @override
  Future<void> saveTokens(AuthTokensModel value) async => tokens = value;

  @override
  Future<void> saveUser(UserModel user) async => savedUser = user;

  @override
  Future<void> clearAuthData() async {
    clears++;
    tokens = null;
  }
}

class _Remote with _Unstubbed implements AuthRemoteDataSource {
  _Remote({this.onRefresh, this.onGetCustomer});

  final Future<AuthTokensModel> Function(String refreshToken)? onRefresh;
  final Future<LoginResponseModel> Function()? onGetCustomer;

  @override
  Future<AuthTokensModel> refreshToken(String refreshToken) =>
      onRefresh!(refreshToken);

  @override
  Future<LoginResponseModel> getCustomer() => onGetCustomer!();
}

LoginResponseModel _customer() => LoginResponseModel(
      status: 200,
      data: UserModel(userId: '7', firstname: 'An'),
      message: 'ok',
    );

void main() {
  group('Given the server rejects refresh token "old" and the saved one is '
      '"new",', () {
    late _MemoryLocal local;
    late Object? result;

    setUp(() async {
      local = _MemoryLocal(_tokens('new'));
      final repository = AuthRepositoryImpl(
        remoteDataSource: _Remote(
          onRefresh: (_) async => throw UnauthorizedException('rejected'),
        ),
        localDataSource: local,
      );
      result = (await repository.refreshToken('old')).fold((f) => f, (t) => t);
    });

    test('when the refresh runs, then the saved tokens are not cleared.', () {
      expect(local.tokens?.refreshToken, 'new');
    });

    test('when the refresh runs, then it fails as an auth failure.', () {
      expect(result, isA<AuthFailure>());
    });
  });

  group('Given the server rejects refresh token "old" and the saved one is '
      'still "old",', () {
    late _MemoryLocal local;

    setUp(() async {
      local = _MemoryLocal(_tokens('old'));
      final repository = AuthRepositoryImpl(
        remoteDataSource: _Remote(
          onRefresh: (_) async => throw UnauthorizedException('rejected'),
        ),
        localDataSource: local,
      );
      await repository.refreshToken('old');
    });

    test('when the refresh runs, then the saved tokens are cleared.', () {
      expect(local.tokens, isNull);
    });
  });

  group('Given the tokens are refreshed while the user is being fetched,', () {
    late _MemoryLocal local;
    late Object? result;

    setUp(() async {
      local = _MemoryLocal(_tokens('old'));
      final repository = AuthRepositoryImpl(
        remoteDataSource: _Remote(onGetCustomer: () async {
          local.tokens = _tokens('new');
          return _customer();
        }),
        localDataSource: local,
      );
      result = (await repository.getUserDetails()).fold((f) => f, (u) => u);
    });

    test('when the fetch finishes, then it returns the user.', () {
      expect(result, isA<User>());
    });

    test('when the fetch finishes, then the user is saved.', () {
      expect(local.savedUser, isNotNull);
    });
  });

  group('Given the saved tokens are cleared while the user is being fetched,',
      () {
    late _MemoryLocal local;
    late Object? result;

    setUp(() async {
      local = _MemoryLocal(_tokens('old'));
      final repository = AuthRepositoryImpl(
        remoteDataSource: _Remote(onGetCustomer: () async {
          local.tokens = null;
          return _customer();
        }),
        localDataSource: local,
      );
      result = (await repository.getUserDetails()).fold((f) => f, (u) => u);
    });

    test('when the fetch finishes, then it fails as an auth failure.', () {
      expect(result, isA<AuthFailure>());
    });

    test('when the fetch finishes, then the user is not saved.', () {
      expect(local.savedUser, isNull);
    });
  });

  group('Given the saved tokens stay the same while the user is fetched,', () {
    test('when the fetch finishes, then the user is returned.', () async {
      final local = _MemoryLocal(_tokens('old'));
      final repository = AuthRepositoryImpl(
        remoteDataSource: _Remote(onGetCustomer: () async => _customer()),
        localDataSource: local,
      );

      final result = await repository.getUserDetails();

      expect(result.fold((f) => null, (u) => u.userId), '7');
    });
  });

  group('Given the saved refresh token equals the given tokens,', () {
    test('when clearAuthDataIfCurrent runs, then the saved tokens are cleared.',
        () async {
      final local = _MemoryLocal(_tokens('mine'));
      final repository = AuthRepositoryImpl(
        remoteDataSource: _Remote(),
        localDataSource: local,
      );

      await repository.clearAuthDataIfCurrent(
        const AuthTokens(accessToken: 'access-mine', refreshToken: 'mine'),
      );

      expect(local.tokens, isNull);
    });
  });

  group('Given the saved refresh token differs from the given tokens,', () {
    test('when clearAuthDataIfCurrent runs, then the saved tokens stay.',
        () async {
      final local = _MemoryLocal(_tokens('newer'));
      final repository = AuthRepositoryImpl(
        remoteDataSource: _Remote(),
        localDataSource: local,
      );

      await repository.clearAuthDataIfCurrent(
        const AuthTokens(accessToken: 'access-mine', refreshToken: 'mine'),
      );

      expect(local.tokens?.refreshToken, 'newer');
    });
  });

  group('Given no tokens are saved,', () {
    test('when clearAuthDataIfCurrent runs, then nothing is cleared.',
        () async {
      final local = _MemoryLocal(null);
      final repository = AuthRepositoryImpl(
        remoteDataSource: _Remote(),
        localDataSource: local,
      );

      await repository.clearAuthDataIfCurrent(
        const AuthTokens(accessToken: 'access-mine', refreshToken: 'mine'),
      );

      expect(local.clears, 0);
    });
  });
}
