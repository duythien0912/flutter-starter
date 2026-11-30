import 'package:equatable/equatable.dart';
import '../../../../shared/domain/entities/user.dart';

/// Base class for all auth states
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state - not authenticated
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Loading state during authentication operations
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Successfully authenticated
class AuthAuthenticated extends AuthState {
  final User user;
  final bool isFirstLogin;

  const AuthAuthenticated(
    this.user, {
    this.isFirstLogin = false,
  });

  @override
  List<Object?> get props => [user, isFirstLogin];
}

/// Authentication failed
class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

/// User logged out
class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}
