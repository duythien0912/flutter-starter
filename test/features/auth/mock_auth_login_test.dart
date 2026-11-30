import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:app_starter/features/auth/data/datasources/mock_auth_remote_datasource.dart';
import 'package:app_starter/features/auth/data/models/auth_tokens_model.dart';
import 'package:app_starter/features/auth/data/models/login_response_model.dart';
import 'package:app_starter/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:app_starter/features/auth/domain/usecases/otp_login_usecase.dart';

class _MemoryLocal implements AuthLocalDataSource {
  UserModel? user;
  AuthTokensModel? tokens;

  @override
  Future<void> saveUser(UserModel user) async => this.user = user;

  @override
  Future<void> saveTokens(AuthTokensModel tokens) async => this.tokens = tokens;

  @override
  Future<UserModel?> getUser() async => user;

  @override
  Future<String?> getCustomerId() async => user?.externalId;

  @override
  Future<AuthTokensModel?> getTokens() async => tokens;

  @override
  Future<void> clearAuthData() async {
    user = null;
    tokens = null;
  }

  @override
  Future<bool> isLoggedIn() async => tokens != null;
}

void main() {
  late _MemoryLocal local;
  late OtpLoginUseCase login;

  setUp(() {
    local = _MemoryLocal();
    final remote = MockAuthRemoteDataSource(latency: Duration.zero);
    login = OtpLoginUseCase(
      AuthRepositoryImpl(remoteDataSource: remote, localDataSource: local),
    );
  });

  group('Given the mock API and the code 123456, when an OTP login runs,', () {
    setUp(() => login(phone: '0901234567', otp: '123456'));

    test('then the tokens are stored.', () async {
      expect((await local.getTokens())?.accessToken, isNotEmpty);
    });

    test('then the user carries the phone that was used.', () async {
      expect((await local.getUser())?.mobile, '0901234567');
    });
  });

  group('Given the mock API and a wrong code, when an OTP login runs,', () {
    test('then the login fails and nothing is stored.', () async {
      final result = await login(phone: '0901234567', otp: '000000');

      expect(result.isLeft(), isTrue);
      expect(await local.getTokens(), isNull);
    });
  });
}
