import 'package:dio/dio.dart';
import 'package:app_starter/features/auth/data/models/auth_tokens_model.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import '../models/login_response_model.dart';
import '../../../../core/network/core_network_client.dart';
import '../../../../core/error/exceptions.dart';

/// Data-layer result from the verify-otp endpoint.
class VerifyOtpResult {
  final AuthTokensModel? tokens;
  final bool isRegistered;

  const VerifyOtpResult({
    this.tokens,
    this.isRegistered = true,
  });

  bool get hasTokens => tokens != null;
}

abstract class AuthRemoteDataSource {
  /// POST /auth/mobile/request-otp
  Future<void> requestOtp({required String phone});

  /// GET /accounts/me
  Future<LoginResponseModel> getCustomer();

  /// POST /auth/mobile/verify-otp
  Future<VerifyOtpResult> verifyOtp({
    required String phone,
    required String otp,
  });

  /// POST /auth/mobile/refresh-token
  Future<AuthTokensModel> refreshToken(String refreshToken);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final CoreNetworkClient networkClient;
  final AppLocalizations Function()? getLocalizations;

  /// Extra headers for request-otp, e.g. an attestation token.
  final Future<Map<String, String>> Function()? requestOtpHeaders;

  AuthRemoteDataSourceImpl({
    required this.networkClient,
    this.getLocalizations,
    this.requestOtpHeaders,
  });

  @override
  Future<LoginResponseModel> getCustomer() async {
    try {
      // Bypass the HTTP cache: this is the authoritative fetch of the user.
      final response =
          await networkClient.get('/accounts/me', forceRefresh: true);
      CoreNetworkClient.ensureSuccess(response);
      return LoginResponseModel.fromJson(response.data);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(
        getLocalizations?.call().errorFailedToLogin ??
            'Failed to get user data. Please try again.',
      );
    }
  }

  @override
  Future<void> requestOtp({required String phone}) async {
    try {
      final headers = await requestOtpHeaders?.call();
      final response = await networkClient.post(
        '/auth/mobile/request-otp',
        data: {'phone': phone},
        options: Options(headers: headers),
        retryOnUnauthorized: false,
      );

      if (response.statusCode == 429) {
        throw ServerException(
          getLocalizations?.call().otpRateLimitExceeded ??
              'Too many OTP requests. Please try again later.',
          statusCode: 429,
        );
      }

      if (response.statusCode != null && response.statusCode! >= 400) {
        throw ServerException(
          getLocalizations?.call().errorGeneric ??
              'Failed to send OTP. Please try again.',
        );
      }
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(
        getLocalizations?.call().errorGeneric ??
            'Failed to send OTP. Please try again.',
      );
    }
  }

  @override
  Future<VerifyOtpResult> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    try {
      final response = await networkClient.post(
        '/auth/mobile/verify-otp',
        data: {'phone': phone, 'otp': otp},
        retryOnUnauthorized: false,
      );

      // Backend returns 401 for invalid OTP
      if (response.statusCode == 401) {
        throw ServerException(
          getLocalizations?.call().otpError ?? 'Wrong OTP, please try again',
          statusCode: 401,
        );
      }

      if (response.data == null || response.data is! Map<String, dynamic>) {
        throw ServerException(
          getLocalizations?.call().errorFailedToLogin ??
              'Failed to verify OTP. Please try again.',
        );
      }

      final data = response.data['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ServerException(
          getLocalizations?.call().errorFailedToLogin ??
              'Failed to verify OTP. Please try again.',
        );
      }

      final accessToken = data['access_token'];
      final refreshToken = data['refresh_token'];
      if (accessToken == null ||
          accessToken is! String ||
          accessToken.isEmpty ||
          refreshToken == null ||
          refreshToken is! String ||
          refreshToken.isEmpty) {
        throw ServerException(
          getLocalizations?.call().errorFailedToLogin ??
              'Failed to verify OTP. Please try again.',
        );
      }

      return VerifyOtpResult(
        tokens: AuthTokensModel(
          accessToken: accessToken,
          refreshToken: refreshToken,
        ),
        isRegistered: data['is_registered'] as bool? ?? true,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(
        getLocalizations?.call().errorFailedToLogin ??
            'Failed to verify OTP. Please try again.',
      );
    }
  }

  @override
  Future<AuthTokensModel> refreshToken(String refreshToken) async {
    try {
      final response = await networkClient.post(
        '/auth/mobile/refresh-token',
        data: {'refresh_token': refreshToken},
        retryOnUnauthorized: false,
        // A replay could send a refresh token the server already rotated.
        options: Options(extra: {RetryInterceptor.noRetryKey: true}),
      );

      final status = response.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        throw UnauthorizedException('Refresh token rejected ($status)');
      }

      final data = response.data['data'] as Map<String, dynamic>?;
      if (data == null ||
          data['access_token'] == null ||
          (data['access_token'] as String).isEmpty) {
        throw ServerException(
          getLocalizations?.call().errorFailedToRefreshToken ??
              'Failed to refresh token. Please try again.',
        );
      }

      return AuthTokensModel(
        accessToken: data['access_token'] as String,
        // Without rotation the server omits refresh_token; keep the current one.
        refreshToken: switch (data['refresh_token']) {
          final String rotated when rotated.isNotEmpty => rotated,
          _ => refreshToken,
        },
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw ServerException(
        getLocalizations?.call().errorFailedToRefreshToken ??
            'Failed to refresh token. Please try again.',
      );
    }
  }
}
