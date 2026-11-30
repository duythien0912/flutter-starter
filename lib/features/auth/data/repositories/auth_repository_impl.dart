import 'package:dartz/dartz.dart';
import '../../../../shared/domain/entities/user.dart';
import '../../domain/entities/auth_tokens.dart';
import '../../domain/entities/verify_otp_result.dart' as domain;
import '../../domain/repositories/auth_repository.dart';
import '../datasources/otp_auth_remote_datasource.dart';
import '../datasources/auth_local_datasource.dart';
import '../models/auth_tokens_model.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/data/base_repository.dart';

class AuthRepositoryImpl extends BaseRepository implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, void>> saveTokens(AuthTokens tokens) async {
    return handleRepositoryCall(
      () => localDataSource.saveTokens(AuthTokensModel.fromEntity(tokens)),
      errorContext: 'Error saving tokens',
    );
  }

  @override
  Future<Either<Failure, User>> getUserDetails() async {
    return handleRepositoryCall(
      () async {
        final customerResponse = await remoteDataSource.getCustomer();
        // Logged out during the call: don't save the user back. A token refresh
        // during the call rotates the tokens, so their values can't be compared.
        if (await localDataSource.getTokens() == null) {
          throw UnauthorizedException('Session changed during user fetch');
        }
        final userModel = customerResponse.data;
        await localDataSource.saveUser(userModel);
        return userModel.toEntity();
      },
      errorContext: 'Error getting user details',
    );
  }

  @override
  Future<Either<Failure, AuthTokens>> refreshToken(String refreshToken) async {
    try {
      final tokensModel = await remoteDataSource.refreshToken(refreshToken);
      // Logout or a new login during the call: don't bring old tokens back.
      final saved = await localDataSource.getTokens();
      if (saved?.refreshToken != refreshToken) {
        return const Left(AuthFailure('Session changed during refresh'));
      }
      await localDataSource.saveTokens(tokensModel);
      return Right(tokensModel.toEntity());
    } on UnauthorizedException catch (e) {
      // Only end the session this refresh belonged to, not a newer login.
      final saved = await localDataSource.getTokens();
      if (saved?.refreshToken == refreshToken) {
        await localDataSource.clearAuthData();
      }
      return Left(AuthFailure(e.message));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(ServerFailure('Unexpected error during token refresh: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    return handleRepositoryCall(
      () => localDataSource.clearAuthData(),
      errorContext: 'Failed to logout',
    );
  }

  @override
  Future<bool> isLoggedIn() async {
    try {
      return await localDataSource.isLoggedIn();
    } catch (e) {
      return false;
    }
  }

  @override
  Future<User?> getCurrentUser() async {
    try {
      final userModel = await localDataSource.getUser();
      return userModel?.toEntity();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<String?> getCustomerId() async {
    try {
      return await localDataSource.getCustomerId();
    } catch (e) {
      return null;
    }
  }

  @override
  Future<Either<Failure, void>> clearAuthData() async {
    return logout();
  }

  @override
  Future<Either<Failure, void>> clearAuthDataIfCurrent(
      AuthTokens tokens) async {
    return handleRepositoryCall(
      () async {
        final saved = await localDataSource.getTokens();
        if (saved?.refreshToken == tokens.refreshToken) {
          await localDataSource.clearAuthData();
        }
      },
      errorContext: 'Failed to clear auth data',
    );
  }

  @override
  Future<Either<Failure, void>> requestOtp({required String phone}) async {
    return handleRepositoryCall(
      () => remoteDataSource.requestOtp(phone: phone),
      errorContext: 'Failed to request OTP',
    );
  }

  @override
  Future<Either<Failure, domain.VerifyOtpResult>> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    return handleRepositoryCall(
      () async {
        final result = await remoteDataSource.verifyOtp(phone: phone, otp: otp);
        return domain.VerifyOtpResult(
          tokens: result.tokens?.toEntity(),
          isRegistered: result.isRegistered,
        );
      },
      errorContext: 'Failed to verify OTP',
    );
  }
}
