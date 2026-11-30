import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/login_result.dart';
import '../repositories/auth_repository.dart';

class OtpLoginResult {
  final LoginResult? loginResult;

  const OtpLoginResult({this.loginResult});

  bool get isAuthenticated => loginResult != null;
}

/// Verifies the OTP, saves the tokens and loads the user.
class OtpLoginUseCase {
  final AuthRepository repository;

  OtpLoginUseCase(this.repository);

  /// [isVerificationCurrent] false means the user cancelled: tokens this call
  /// saved are removed again, unless a newer login replaced them.
  Future<Either<Failure, OtpLoginResult>> call({
    required String phone,
    required String otp,
    bool Function()? isVerificationCurrent,
  }) async {
    try {
      final verifyResult = await repository.verifyOtp(phone: phone, otp: otp);

      if (isVerificationCurrent?.call() == false) {
        return Left(ServerFailure('OTP verification cancelled'));
      }

      return await verifyResult.fold(
        (failure) => Left(failure),
        (result) async {
          if (!result.hasTokens) {
            return Left(ServerFailure('Unexpected response from verify-otp'));
          }

          final tokens = result.tokens!;
          final saveResult = await repository.saveTokens(tokens);
          if (isVerificationCurrent?.call() == false) {
            await repository.clearAuthDataIfCurrent(tokens);
            return Left(ServerFailure('OTP verification cancelled'));
          }
          final saveError = saveResult.fold((f) => f, (_) => null);
          if (saveError != null) return Left(saveError);

          final userResult = await repository.getUserDetails();
          if (isVerificationCurrent?.call() == false) {
            await repository.clearAuthDataIfCurrent(tokens);
            return Left(ServerFailure('OTP verification cancelled'));
          }

          return await userResult
              .fold<Future<Either<Failure, OtpLoginResult>>>(
            (failure) async {
              await repository.clearAuthDataIfCurrent(tokens);
              return Left(failure);
            },
            (user) async => Right(
              OtpLoginResult(
                loginResult: LoginResult(
                  user: user,
                  tokens: tokens,
                  isFirstLogin: !result.isRegistered,
                ),
              ),
            ),
          );
        },
      );
    } catch (e) {
      return Left(ServerFailure('Unexpected error during OTP login: $e'));
    }
  }
}
