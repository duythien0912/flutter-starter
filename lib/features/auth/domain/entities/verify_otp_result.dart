import 'auth_tokens.dart';

class VerifyOtpResult {
  final AuthTokens? tokens;
  final bool isRegistered;

  const VerifyOtpResult({
    this.tokens,
    this.isRegistered = true,
  });

  bool get hasTokens => tokens != null;
}
