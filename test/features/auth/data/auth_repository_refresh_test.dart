import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:app_starter/features/auth/data/datasources/otp_auth_remote_datasource.dart';
import 'package:app_starter/features/auth/data/models/auth_tokens_model.dart';
import 'package:app_starter/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

mixin _Unstubbed {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// Clears the stored tokens while the refresh call is out, like a logout would.
class _LogoutDuringRefresh with _Unstubbed implements AuthRemoteDataSource {
  _LogoutDuringRefresh(this.local);

  final _MemoryLocal local;

  @override
  Future<AuthTokensModel> refreshToken(String refreshToken) async {
    local.tokens = null;
    return AuthTokensModel(accessToken: 'access-2', refreshToken: 'refresh-2');
  }
}

class _MemoryLocal with _Unstubbed implements AuthLocalDataSource {
  AuthTokensModel? tokens =
      AuthTokensModel(accessToken: 'access-1', refreshToken: 'refresh-1');

  @override
  Future<AuthTokensModel?> getTokens() async => tokens;

  @override
  Future<void> saveTokens(AuthTokensModel value) async => tokens = value;
}

void main() {
  group('Given the user logs out while a token refresh is in flight,', () {
    late _MemoryLocal local;
    late Object? result;

    setUp(() async {
      local = _MemoryLocal();
      final repository = AuthRepositoryImpl(
        remoteDataSource: _LogoutDuringRefresh(local),
        localDataSource: local,
      );
      result = (await repository.refreshToken('refresh-1')).fold(
        (failure) => failure,
        (tokens) => tokens,
      );
    });

    test('then the refreshed tokens are not saved.', () {
      expect(local.tokens, isNull);
    });

    test('then the refresh fails as an auth failure.', () {
      expect(result, isA<AuthFailure>());
    });
  });
}
