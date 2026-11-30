import 'package:dartz/dartz.dart';
import 'package:app_starter/core/services/sentry_config.dart';
import '../error/failures.dart';
import '../error/exceptions.dart';

abstract class BaseRepository {
  Future<Either<Failure, T>> handleRepositoryCall<T>(
    Future<T> Function() operation, {
    String? errorContext,
  }) async {
    try {
      final result = await operation();
      return Right(result);
    } on UnauthorizedException catch (e) {
      return Left(AuthFailure(e.message));
    } on ValidationException catch (e) {
      return Left(ValidationFailure(e.message));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on ServerException catch (e) {
      final statusCode = e.statusCode;
      return Left(statusCode == null
          ? ServerFailure(e.message)
          : HttpStatusFailure(e.message, statusCode));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e, stackTrace) {
      final message =
          errorContext != null ? '$errorContext: $e' : 'Unexpected error: $e';
      SentryConfig.captureException(e, stackTrace: stackTrace, hint: message);
      return Left(ServerFailure(message));
    }
  }
}
