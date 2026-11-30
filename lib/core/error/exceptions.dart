abstract class AppException implements Exception {
  String get message;
}

class ServerException extends AppException {
  @override
  final String message;
  final int? statusCode;
  ServerException(this.message, {this.statusCode});
}

class CacheException extends AppException {
  @override
  final String message;
  CacheException([this.message = 'Cache error occurred']);
}

class NetworkException extends AppException {
  @override
  final String message;
  NetworkException([this.message = 'Network connection failed']);
}

class UnauthorizedException extends AppException {
  @override
  final String message;
  UnauthorizedException([this.message = 'Unauthorized access']);
}

class ValidationException extends AppException {
  @override
  final String message;
  ValidationException([this.message = 'Validation failed']);
}
