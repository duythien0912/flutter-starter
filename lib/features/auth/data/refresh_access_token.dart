import '../../../core/error/exceptions.dart';
import '../../../core/error/failures.dart';
import '../domain/repositories/auth_repository.dart';
import 'datasources/auth_local_datasource.dart';

/// The network client's refresh callback. Only [UnauthorizedException] ends
/// the session; offline and server failures keep it for the next request.
Future<String> refreshAccessToken(
  AuthRepository repository,
  AuthLocalDataSource localDataSource,
) async {
  final savedTokens = await localDataSource.getTokens();
  if (savedTokens == null || savedTokens.refreshToken.isEmpty) {
    throw UnauthorizedException('No refresh token available');
  }

  final result = await repository.refreshToken(savedTokens.refreshToken);
  return result.fold<String>(
    (failure) => throw switch (failure) {
      AuthFailure() => UnauthorizedException(failure.message),
      NetworkFailure() => NetworkException(failure.message),
      _ => ServerException(failure.message),
    },
    (tokens) => tokens.accessToken,
  );
}
