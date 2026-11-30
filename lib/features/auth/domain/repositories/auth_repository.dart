import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../shared/domain/entities/user.dart';
import '../entities/auth_tokens.dart';
import '../entities/verify_otp_result.dart';

abstract class AuthRepository {
  Future<Either<Failure, void>> saveTokens(AuthTokens tokens);

  Future<Either<Failure, User>> getUserDetails();

  Future<Either<Failure, AuthTokens>> refreshToken(String refreshToken);

  Future<Either<Failure, void>> logout();

  Future<bool> isLoggedIn();

  Future<User?> getCurrentUser();

  Future<String?> getCustomerId();

  Future<Either<Failure, void>> clearAuthData();

  /// Clears auth data only while [tokens] are still the saved session.
  Future<Either<Failure, void>> clearAuthDataIfCurrent(AuthTokens tokens);

  Future<Either<Failure, void>> requestOtp({required String phone});

  Future<Either<Failure, VerifyOtpResult>> verifyOtp({
    required String phone,
    required String otp,
  });
}
