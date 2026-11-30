import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/auth/domain/entities/auth_tokens.dart';
import 'package:app_starter/features/auth/domain/entities/verify_otp_result.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/features/auth/domain/usecases/otp_login_usecase.dart';
import 'package:app_starter/shared/domain/entities/user.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

const _tokens = AuthTokens(accessToken: 'access', refreshToken: 'refresh');

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.userResult});

  final Either<Failure, User>? userResult;

  /// Runs inside saveTokens and getUserDetails, to cancel the login there.
  void Function()? onSave;
  void Function()? onGetUser;

  final saved = <AuthTokens>[];
  final clearedIfCurrent = <AuthTokens>[];

  @override
  Future<Either<Failure, VerifyOtpResult>> verifyOtp({
    required String phone,
    required String otp,
  }) async =>
      const Right(VerifyOtpResult(tokens: _tokens));

  @override
  Future<Either<Failure, void>> saveTokens(AuthTokens tokens) async {
    saved.add(tokens);
    onSave?.call();
    return const Right(null);
  }

  @override
  Future<Either<Failure, User>> getUserDetails() async {
    onGetUser?.call();
    return userResult ?? const Right(User(userId: '7'));
  }

  @override
  Future<Either<Failure, void>> clearAuthDataIfCurrent(
      AuthTokens tokens) async {
    clearedIfCurrent.add(tokens);
    return const Right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  group('Given the login is cancelled after the tokens are saved,', () {
    late _FakeAuthRepository repository;
    late Either<Failure, OtpLoginResult> result;

    setUp(() async {
      var cancelled = false;
      repository = _FakeAuthRepository()..onSave = () => cancelled = true;
      result = await OtpLoginUseCase(repository).call(
        phone: '0900000000',
        otp: '123456',
        isVerificationCurrent: () => !cancelled,
      );
    });

    test('when the use case finishes, then those tokens are rolled back.', () {
      expect(repository.clearedIfCurrent, [_tokens]);
    });

    test('when the use case finishes, then the login fails.', () {
      expect(result.isLeft(), isTrue);
    });
  });

  group('Given the login is cancelled while the user is being fetched,', () {
    late _FakeAuthRepository repository;

    setUp(() async {
      var cancelled = false;
      repository = _FakeAuthRepository()..onGetUser = () => cancelled = true;
      await OtpLoginUseCase(repository).call(
        phone: '0900000000',
        otp: '123456',
        isVerificationCurrent: () => !cancelled,
      );
    });

    test('when the use case finishes, then those tokens are rolled back.', () {
      expect(repository.clearedIfCurrent, [_tokens]);
    });
  });

  group('Given fetching the user fails after the tokens are saved,', () {
    late _FakeAuthRepository repository;
    late Either<Failure, OtpLoginResult> result;

    setUp(() async {
      repository = _FakeAuthRepository(
        userResult: const Left(ServerFailure('boom')),
      );
      result = await OtpLoginUseCase(repository).call(
        phone: '0900000000',
        otp: '123456',
      );
    });

    test('when the use case finishes, then those tokens are rolled back.', () {
      expect(repository.clearedIfCurrent, [_tokens]);
    });

    test('when the use case finishes, then the user-fetch failure is returned.',
        () {
      expect(result, const Left<Failure, OtpLoginResult>(ServerFailure('boom')));
    });
  });

  group('Given the login succeeds and is never cancelled,', () {
    late _FakeAuthRepository repository;
    late Either<Failure, OtpLoginResult> result;

    setUp(() async {
      repository = _FakeAuthRepository();
      result = await OtpLoginUseCase(repository).call(
        phone: '0900000000',
        otp: '123456',
        isVerificationCurrent: () => true,
      );
    });

    test('when the use case finishes, then the tokens are kept.', () {
      expect(repository.clearedIfCurrent, isEmpty);
    });

    test('when the use case finishes, then the user is authenticated.', () {
      expect(result.fold((f) => false, (r) => r.isAuthenticated), isTrue);
    });
  });

  group('Given the login is cancelled before any tokens are saved,', () {
    late _FakeAuthRepository repository;

    setUp(() async {
      repository = _FakeAuthRepository();
      await OtpLoginUseCase(repository).call(
        phone: '0900000000',
        otp: '123456',
        isVerificationCurrent: () => false,
      );
    });

    test('when the use case finishes, then no tokens were saved.', () {
      expect(repository.saved, isEmpty);
    });
  });
}
