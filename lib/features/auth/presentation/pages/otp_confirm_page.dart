import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:sms_autofill/sms_autofill.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/utils/toast_utils.dart';
import '../cubit/phone_auth_cubit.dart';
import '../cubit/phone_auth_state.dart';

abstract final class OtpKeys {
  static const input = 'otp-input';
  static const error = 'otp-error';
}

class OtpConfirmPage extends StatefulWidget {
  final String phone;

  const OtpConfirmPage({
    super.key,
    required this.phone,
  });

  @override
  State<OtpConfirmPage> createState() => _OtpConfirmPageState();
}

class _OtpConfirmPageState extends State<OtpConfirmPage>
    with CodeAutoFill, WidgetsBindingObserver {
  static const int _otpLength = 6;
  static const int _resendCooldown = 300; // 5 minutes

  final PinInputController _pinController = PinInputController();

  Timer? _timer;
  int _remainingSeconds = _resendCooldown;
  DateTime? _timerEndTime;
  bool _showError = false;
  String _errorMessage = '';
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimer();
    listenForCode();
  }

  @override
  void codeUpdated() {
    final smsCode = code;
    if (smsCode == null || smsCode.length != _otpLength) return;
    _fillOtpFromCode(smsCode);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cancel();
    _timer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      if (_timerEndTime != null) {
        final remaining = _timerEndTime!.difference(DateTime.now()).inSeconds;
        setState(() {
          _remainingSeconds = remaining > 0 ? remaining : 0;
        });
        if (_remainingSeconds <= 0) {
          _timer?.cancel();
        }
      }
      _restoreOtpFocus();
    }
  }

  void _restoreOtpFocus() {
    if (_pinController.text.length >= _otpLength) return;
    if (context.read<PhoneAuthCubit>().state is PhoneAuthOtpVerifying) return;
    _pinController.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.read<PhoneAuthCubit>().state is PhoneAuthOtpVerifying) {
        return;
      }
      _pinController.requestFocus();
    });
  }

  void _startTimer() {
    _remainingSeconds = _resendCooldown;
    _timerEndTime =
        DateTime.now().add(const Duration(seconds: _resendCooldown));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 0) {
        timer.cancel();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String get _timerText {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _fillOtpFromCode(String code) {
    final digits = code.replaceAll(RegExp(r'\D'), '');
    if (digits.length != _otpLength) return;
    // Setting the full text triggers onCompleted, which submits the OTP.
    _pinController.setText(digits);
  }

  void _clearOtp() {
    _pinController.clear();
    _pinController.requestFocus();
  }

  void _submitOtp(String otp) {
    final cubit = context.read<PhoneAuthCubit>();
    if (cubit.state is PhoneAuthOtpVerifying) return;
    FocusScope.of(context).unfocus();
    cubit.verifyOtp(
      phone: widget.phone,
      otp: otp,
    );
  }

  void _onResend() {
    if (_remainingSeconds > 0 || _isResending) return;
    setState(() => _isResending = true);
    context.read<PhoneAuthCubit>().resendOtp(widget.phone);
  }

  Future<bool> _onBackPressed() async {
    final cubit = context.read<PhoneAuthCubit>();
    if (cubit.state is! PhoneAuthOtpVerifying) return true;

    final shouldPop = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(
          AppLocalizations.of(context)!.otpVerifyingTitle,
          style: WTextStyle.bodyLarge.semiBold,
        ),
        content: Text(
          AppLocalizations.of(context)!.otpVerifyingBackConfirm,
          style: WTextStyle.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppLocalizations.of(context)!.confirm),
          ),
        ],
      ),
    );

    if (shouldPop == true) {
      cubit.cancelVerification();
    }
    return shouldPop ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PhoneAuthCubit, PhoneAuthState>(
      listener: (context, state) {
        if (state is PhoneAuthOtpError) {
          setState(() {
            _showError = true;
            _errorMessage = state.message;
            _isResending = false;
          });
          _clearOtp();
        } else if (state is PhoneAuthOtpResent) {
          _startTimer();
          setState(() {
            _showError = false;
            _isResending = false;
          });
          ToastUtils.showSuccess(
            AppLocalizations.of(context)!.otpResendSuccess,
            gravity: ToastGravity.TOP,
          );
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final shouldPop = await _onBackPressed();
          if (!context.mounted) return;
          if (shouldPop) {
            context.pop();
          }
        },
        child: Stack(
          children: [
            Scaffold(
              backgroundColor: WColors.white,
              body: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: 8.fw, top: 8.fw),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Container(
                          width: 28.fw,
                          height: 28.fw,
                          decoration: const ShapeDecoration(
                            color: WColors.slate100,
                            shape: CircleBorder(),
                          ),
                          child: Icon(
                            Icons.chevron_left,
                            color: WColors.textPrimary,
                            size: 20.fw,
                          ),
                        ),
                        onPressed: () async {
                          final shouldPop = await _onBackPressed();
                          if (!context.mounted) return;
                          if (shouldPop) {
                            context.pop();
                          }
                        },
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: 24.fw),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 16.fw),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                opacity: animation,
                                child: SizeTransition(
                                  sizeFactor: animation,
                                  child: child,
                                ),
                              ),
                              child: _showError
                                  ? KeyedSubtree(
                                      key: const ValueKey('error-banner'),
                                      child: _buildErrorBanner(),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 56.fw,
                              color: WColors.primary,
                            ),
                            SizedBox(height: 16.fw),
                            Text(
                              AppLocalizations.of(context)!.otpTitle,
                              style: WTextStyle.headingMedium,
                            ),
                            SizedBox(height: 8.fw),
                            Text.rich(
                              TextSpan(
                                style: WTextStyle.bodyMedium.copyWith(
                                  color: WColors.slate500,
                                ),
                                children: [
                                  TextSpan(
                                    text:
                                        '${AppLocalizations.of(context)!.otpSubtitle}\n',
                                  ),
                                  TextSpan(
                                    text: widget.phone,
                                    style: WTextStyle.bodyMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: WColors.slate950,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 24.fw),
                            _buildOtpFields(),
                            SizedBox(height: 24.fw),
                            _buildResendRow(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            BlocBuilder<PhoneAuthCubit, PhoneAuthState>(
              builder: (context, state) {
                if (state is! PhoneAuthOtpVerifying) {
                  return const SizedBox.shrink();
                }
                return Container(
                  color: Colors.white.withValues(alpha: 0.6),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: WColors.primary,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Semantics(
      identifier: OtpKeys.error,
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: 16.fw),
        padding: EdgeInsets.symmetric(horizontal: 16.fw, vertical: 12.fw),
        decoration: BoxDecoration(
          color: WColors.red50,
          borderRadius: BorderRadius.circular(12.fr),
          border: Border.all(color: WColors.red200),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: WColors.red500, size: 20.fw),
            SizedBox(width: 8.fw),
            Expanded(
              child: Text(
                _errorMessage.isNotEmpty
                    ? _errorMessage
                    : AppLocalizations.of(context)!.otpError,
                style: WTextStyle.bodyMedium.copyWith(color: WColors.red500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtpFields() {
    return BlocBuilder<PhoneAuthCubit, PhoneAuthState>(
      builder: (context, state) {
        final isVerifying = state is PhoneAuthOtpVerifying;
        final borderColor = _showError ? WColors.red300 : WColors.slate200;

        return IgnorePointer(
          ignoring: isVerifying,
          child: Opacity(
            opacity: isVerifying ? 0.5 : 1.0,
            child: Semantics(
              identifier: OtpKeys.input,
              child: MaterialPinField(
                length: _otpLength,
                pinController: _pinController,
                autoFocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                enableAutofill: true,
                autofillHints: const [AutofillHints.oneTimeCode],
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                theme: MaterialPinTheme(
                  shape: MaterialPinShape.outlined,
                  cellSize: Size(48.fw, 52.5.fw),
                  borderRadius: BorderRadius.circular(8.fr),
                  borderWidth: 1,
                  focusedBorderWidth: 1.5,
                  fillColor: WColors.white,
                  focusedFillColor: WColors.white,
                  filledFillColor: WColors.white,
                  followingFillColor: WColors.white,
                  completeFillColor: WColors.white,
                  errorFillColor: WColors.white,
                  disabledFillColor: WColors.white,
                  borderColor: borderColor,
                  filledBorderColor: borderColor,
                  followingBorderColor: borderColor,
                  completeBorderColor: borderColor,
                  focusedBorderColor:
                      _showError ? WColors.red500 : WColors.slate400,
                  textStyle: WTextStyle.headingMedium,
                  cursorColor: WColors.red500,
                ),
                onChanged: (value) {
                  if (value.isNotEmpty && _showError) {
                    setState(() => _showError = false);
                  }
                },
                onCompleted: _submitOtp,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildResendRow() {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: _isResending
            ? Row(
                key: const ValueKey('resending'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14.fw,
                    height: 14.fw,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: WColors.slate500,
                    ),
                  ),
                  SizedBox(width: 8.fw),
                  Text(
                    AppLocalizations.of(context)!.otpResending,
                    style: WTextStyle.bodyMedium.copyWith(
                      color: WColors.slate500,
                    ),
                  ),
                ],
              )
            : _remainingSeconds > 0
                ? Row(
                    key: const ValueKey('timer'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.otpResendTimer,
                        style: WTextStyle.bodyMedium.copyWith(
                          color: WColors.slate500,
                        ),
                      ),
                      SizedBox(
                        width: 50.fw,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (child, animation) =>
                              FadeTransition(opacity: animation, child: child),
                          child: Text(
                            _timerText,
                            key: ValueKey<String>(_timerText),
                            style: WTextStyle.bodyMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: WColors.slate950,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : GestureDetector(
                    key: const ValueKey('resend'),
                    onTap: _onResend,
                    child: Text.rich(
                      TextSpan(
                        style: WTextStyle.bodyMedium.copyWith(
                          color: WColors.slate500,
                        ),
                        children: [
                          TextSpan(text: l10n.otpResendTimer),
                          TextSpan(
                            text: l10n.otpResend,
                            style: WTextStyle.bodyMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: WColors.primary,
                              decoration: TextDecoration.underline,
                              decorationColor: WColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}
