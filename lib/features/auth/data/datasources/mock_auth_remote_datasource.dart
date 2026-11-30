import 'package:app_starter/features/auth/data/models/auth_tokens_model.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import '../../../../core/error/exceptions.dart';
import '../models/login_response_model.dart';
import 'otp_auth_remote_datasource.dart';

/// In-memory stand-in for the auth API: any phone works, the OTP is [validOtp].
class MockAuthRemoteDataSource implements AuthRemoteDataSource {
  MockAuthRemoteDataSource({
    this.getLocalizations,
    this.latency = const Duration(milliseconds: 400),
  });

  static const String validOtp = '123456';

  final AppLocalizations Function()? getLocalizations;
  final Duration latency;

  String? _phone;

  @override
  Future<void> requestOtp({required String phone}) async {
    await Future<void>.delayed(latency);
    _phone = phone;
  }

  @override
  Future<VerifyOtpResult> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    await Future<void>.delayed(latency);
    if (otp != validOtp) {
      throw ServerException(
        getLocalizations?.call().otpError ?? 'Wrong OTP, please try again',
        statusCode: 401,
      );
    }
    _phone = phone;
    return VerifyOtpResult(
      tokens: AuthTokensModel(
        accessToken: 'mock-access-token',
        refreshToken: 'mock-refresh-token',
      ),
    );
  }

  @override
  Future<LoginResponseModel> getCustomer() async {
    await Future<void>.delayed(latency);
    return LoginResponseModel(
      status: 200,
      message: 'ok',
      data: UserModel(
        userId: 'mock-user',
        externalId: 'mock-user',
        firstname: 'Demo',
        lastname: 'User',
        mobile: _phone,
      ),
    );
  }

  @override
  Future<AuthTokensModel> refreshToken(String refreshToken) async {
    await Future<void>.delayed(latency);
    return AuthTokensModel(
      accessToken: 'mock-access-token',
      refreshToken: 'mock-refresh-token',
    );
  }
}
