import 'package:equatable/equatable.dart';

/// States for phone OTP authentication flow
abstract class PhoneAuthState extends Equatable {
  const PhoneAuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state — ready for phone input
class PhoneAuthInitial extends PhoneAuthState {
  const PhoneAuthInitial();
}

/// Requesting OTP — loading spinner on continue button
class PhoneAuthOtpRequesting extends PhoneAuthState {
  const PhoneAuthOtpRequesting();
}

/// OTP sent successfully — navigate to OTP screen
class PhoneAuthOtpSent extends PhoneAuthState {
  final String phone;

  const PhoneAuthOtpSent(this.phone);

  @override
  List<Object?> get props => [phone];
}

/// Verifying OTP — loading spinner on OTP screen
class PhoneAuthOtpVerifying extends PhoneAuthState {
  const PhoneAuthOtpVerifying();
}

/// OTP verification or request failed
class PhoneAuthOtpError extends PhoneAuthState {
  final String message;

  const PhoneAuthOtpError(this.message);

  @override
  List<Object?> get props => [message];
}

/// OTP resent successfully
class PhoneAuthOtpResent extends PhoneAuthState {
  final String phone;

  const PhoneAuthOtpResent(this.phone);

  @override
  List<Object?> get props => [phone];
}
