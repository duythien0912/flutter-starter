import '../../../../shared/domain/entities/user.dart';
import 'auth_tokens.dart';

class LoginResult {
  final User user;
  final AuthTokens tokens;
  final bool isFirstLogin;

  const LoginResult({
    required this.user,
    required this.tokens,
    required this.isFirstLogin,
  });
}
