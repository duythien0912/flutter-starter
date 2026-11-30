import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:app_starter/shared/cubits/safe_cubit.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/analytics/domain/track.dart';
import '../../../../core/services/sentry_config.dart';
import '../../../../core/services/sentry_identifier_service.dart';
import '../cubit/auth_state.dart';
import '../cubit/phone_auth_state.dart';
import '../../domain/usecases/request_otp_usecase.dart';
import '../../domain/usecases/otp_login_usecase.dart';

/// Cubit managing the phone number + OTP login flow.
///
/// Emits [PhoneAuthState] for OTP request/verify UI states.
/// On successful login, calls [onAuthenticated] which should emit
/// [AuthAuthenticated] on the main [AuthCubit].
class PhoneAuthCubit extends SafeCubit<PhoneAuthState> {
  final RequestOtpUseCase requestOtpUseCase;
  final OtpLoginUseCase otpLoginUseCase;
  final void Function(AuthAuthenticated state) onAuthenticated;

  /// Incremented on each [cancelVerification] call. If the token changes
  /// between the start and end of [verifyOtp], the result is discarded.
  int _verifyToken = 0;

  PhoneAuthCubit({
    required this.requestOtpUseCase,
    required this.otpLoginUseCase,
    required this.onAuthenticated,
  }) : super(const PhoneAuthInitial());

  /// Cancel an in-flight OTP verification. The network call will complete
  /// but its result will be silently discarded.
  void cancelVerification() {
    _verifyToken++;
    safeEmit(const PhoneAuthInitial());
  }

  /// Request OTP to be sent to the given phone number
  Future<void> requestOtp(String phone) async {
    if (state is PhoneAuthOtpRequesting) return;
    safeEmit(const PhoneAuthOtpRequesting());

    final result = await requestOtpUseCase(phone: phone);

    result.fold(
      (failure) => safeEmit(PhoneAuthOtpError(failure.message)),
      (_) => safeEmit(PhoneAuthOtpSent(phone)),
    );
  }

  /// Resend OTP to the same phone number
  Future<void> resendOtp(String phone) async {
    if (state is PhoneAuthOtpRequesting) return;
    safeEmit(const PhoneAuthOtpRequesting());
    final result = await requestOtpUseCase(phone: phone);

    result.fold(
      (failure) => safeEmit(PhoneAuthOtpError(failure.message)),
      (_) => safeEmit(PhoneAuthOtpResent(phone)),
    );
  }

  /// Verify OTP and complete the login flow.
  Future<void> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    if (state is PhoneAuthOtpVerifying) return;
    safeEmit(const PhoneAuthOtpVerifying());

    final currentToken = _verifyToken;

    final result = await otpLoginUseCase(
      phone: phone,
      otp: otp,
      isVerificationCurrent: () => _verifyToken == currentToken,
    );

    // Verification was cancelled while the request was in-flight
    if (_verifyToken != currentToken) return;

    final OtpLoginResult? success = result.fold(
      (failure) {
        safeEmit(PhoneAuthOtpError(failure.message));
        return null;
      },
      (otpLoginResult) => otpLoginResult,
    );
    if (success == null) return;
    final loginResult = success.loginResult!;

    // Sent only once the session is actually accepted.
    trackEvent(AnalyticsEvents.login, {'method': 'phone-otp'});

    // Before any await: the tokens are saved, so a cancel must not leave the
    // UI signed out while the session stays on disk.
    onAuthenticated(
      AuthAuthenticated(
        loginResult.user,
        isFirstLogin: loginResult.isFirstLogin,
      ),
    );

    unawaited(_recordLoginInSentry(loginResult.user.externalId ?? 'unknown'));
  }

  Future<void> _recordLoginInSentry(String externalId) async {
    // No setUser here: AuthCubit sets the Sentry user, and a late call could
    // re-tag a session that has already logged out.
    try {
      final sentryId = await SentryIdentifierService.instance
          .getCachedIdentifier(externalId);
      SentryConfig.addBreadcrumb(
        'User logged in via phone OTP',
        category: 'auth',
        data: {'sentry_id': sentryId ?? 'unknown', 'method': 'phone_otp'},
      );
    } catch (e) {
      debugPrint('[PhoneAuthCubit] Failed to record login in Sentry: $e');
    }
  }
}
