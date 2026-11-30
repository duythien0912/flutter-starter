import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/auth/domain/entities/auth_tokens.dart';
import 'package:app_starter/features/auth/domain/entities/verify_otp_result.dart';
import 'package:app_starter/features/auth/domain/repositories/auth_repository.dart';
import 'package:app_starter/features/auth/domain/usecases/otp_login_usecase.dart';
import 'package:app_starter/features/auth/domain/usecases/request_otp_usecase.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_state.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_state.dart';
import 'package:app_starter/shared/domain/entities/user.dart';

import '../../../../helpers/recording_analytics_repo.dart';

const _phone = '0901234567';
const _tokens = AuthTokens(accessToken: 'a', refreshToken: 'r');
const _user = User(externalId: 'u-1', firstname: 'A');

class _Repo implements AuthRepository {
  Either<Failure, void> requestResult = const Right(null);
  final verifyResults = <Either<Failure, VerifyOtpResult>>[];

  @override
  Future<Either<Failure, void>> requestOtp({required String phone}) async =>
      requestResult;

  @override
  Future<Either<Failure, VerifyOtpResult>> verifyOtp({
    required String phone,
    required String otp,
  }) async =>
      verifyResults.removeAt(0);

  @override
  Future<Either<Failure, void>> saveTokens(AuthTokens tokens) async =>
      const Right(null);

  @override
  Future<Either<Failure, User>> getUserDetails() async => const Right(_user);

  @override
  Future<Either<Failure, void>> clearAuthData() async => const Right(null);

  @override
  Future<Either<Failure, void>> clearAuthDataIfCurrent(AuthTokens tokens) async =>
      const Right(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Repo repo;
  late PhoneAuthCubit cubit;
  late RecordingAnalyticsRepo analytics;
  late List<AuthAuthenticated> authenticated;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    analytics = await registerRecordingAnalytics();
    repo = _Repo();
    authenticated = [];
    cubit = PhoneAuthCubit(
      requestOtpUseCase: RequestOtpUseCase(repo),
      otpLoginUseCase: OtpLoginUseCase(repo),
      onAuthenticated: authenticated.add,
    );
  });

  tearDown(() => cubit.close());

  group('Given the OTP request succeeds, when the phone is submitted,', () {
    setUp(() => cubit.requestOtp(_phone));

    test('then the cubit reports the OTP as sent to that phone.', () {
      expect(cubit.state, const PhoneAuthOtpSent(_phone));
    });
  });

  group('Given the OTP request fails, when the phone is submitted,', () {
    setUp(() async {
      repo.requestResult = const Left(ServerFailure('Boom'));
      await cubit.requestOtp(_phone);
    });

    test('then the cubit reports the failure message.', () {
      expect(cubit.state, const PhoneAuthOtpError('Boom'));
    });
  });

  group('Given a valid code, when the OTP is verified,', () {
    setUp(() async {
      repo.verifyResults.add(const Right(VerifyOtpResult(tokens: _tokens)));
      await cubit.verifyOtp(phone: _phone, otp: '123456');
      await pumpEventQueue();
    });

    test('then the signed-in user is handed to the auth callback.', () {
      expect(authenticated.single.user, _user);
    });

    test('then a single phone-otp login event is tracked.', () {
      expect(analytics.named('login'), [
        {'method': 'phone-otp'}
      ]);
    });
  });

  group('Given a wrong code, when the OTP is verified,', () {
    setUp(() async {
      repo.verifyResults.add(const Left(HttpStatusFailure('Wrong', 401)));
      await cubit.verifyOtp(phone: _phone, otp: '000000');
    });

    test('then the cubit reports the failure message.', () {
      expect(cubit.state, const PhoneAuthOtpError('Wrong'));
    });

    test('then nobody is signed in.', () {
      expect(authenticated, isEmpty);
    });
  });

  group(
      'Given a valid code, when the page is dismissed right after the '
      'verification returns,', () {
    setUp(() async {
      repo.verifyResults.add(const Right(VerifyOtpResult(tokens: _tokens)));
      await cubit.verifyOtp(phone: _phone, otp: '123456');
      cubit.cancelVerification();
      await pumpEventQueue();
    });

    test('then the user whose session was saved is signed in.', () {
      expect(authenticated.single.user, _user);
    });
  });

  group('Given a verification is cancelled while in flight,', () {
    setUp(() async {
      repo.verifyResults.add(const Right(VerifyOtpResult(tokens: _tokens)));
      final pending = cubit.verifyOtp(phone: _phone, otp: '123456');
      cubit.cancelVerification();
      await pending;
      await pumpEventQueue();
    });

    test('then its result is discarded and nobody is signed in.', () {
      expect(authenticated, isEmpty);
    });
  });
}
