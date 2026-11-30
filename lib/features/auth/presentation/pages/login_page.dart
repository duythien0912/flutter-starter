import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/core/router/app_routes.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_cubit.dart';
import 'package:app_starter/features/auth/presentation/cubit/phone_auth_state.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/utils/toast_utils.dart';
import 'package:app_starter/shared/widgets/wbutton.dart';

abstract final class LoginKeys {
  static const phoneField = 'login-phone-input';
  static const continueButton = 'login-continue-button';
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phoneController = TextEditingController();
  bool _showInvalid = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String get _digits => _phoneController.text.replaceAll(RegExp(r'\D'), '');

  // Vietnamese mobile numbers are 10 digits with a leading 0.
  String get _fullPhoneNumber => '0${_digits.replaceFirst(RegExp(r'^0+'), '')}';

  bool get _isValid => _digits.length == 10;

  void _submit() {
    if (!_isValid) {
      setState(() => _showInvalid = true);
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<PhoneAuthCubit>().requestOtp(_fullPhoneNumber);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final padding = MediaQuery.paddingOf(context);

    return BlocListener<PhoneAuthCubit, PhoneAuthState>(
      listener: (context, state) {
        if (state is PhoneAuthOtpSent) {
          final cubit = context.read<PhoneAuthCubit>();
          context.push(
            AppRoutes.otpConfirm,
            extra: {'phone': state.phone, 'cubit': cubit},
          );
        } else if (state is PhoneAuthOtpError) {
          ToastUtils.showError(state.message);
        }
      },
      child: Scaffold(
        backgroundColor: WColors.orange10,
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24.fw,
            padding.top + 64.fw,
            24.fw,
            padding.bottom + 24.fw,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.loginTitle, style: WTextStyle.headingLarge.figma),
              SizedBox(height: 8.fw),
              Text(
                l10n.loginSubtitle,
                style: WTextStyle.bodyMedium.figma
                    .copyWith(color: WColors.slate500),
              ),
              SizedBox(height: 32.fw),
              Semantics(
                identifier: LoginKeys.phoneField,
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  style: WTextStyle.bodyLarge.figma,
                  onChanged: (_) {
                    if (_showInvalid) setState(() => _showInvalid = false);
                  },
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: l10n.loginPhoneLabel,
                    hintText: l10n.loginPhoneHint,
                    errorText: _showInvalid ? l10n.phoneInvalid : null,
                    filled: true,
                    fillColor: WColors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16.fr),
                      borderSide: const BorderSide(color: WColors.slate200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16.fr),
                      borderSide: const BorderSide(color: WColors.slate200),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 24.fw),
              BlocBuilder<PhoneAuthCubit, PhoneAuthState>(
                builder: (context, state) => Semantics(
                  identifier: LoginKeys.continueButton,
                  button: true,
                  child: WButton(
                    onPressed: _submit,
                    text: l10n.loginContinue,
                    isFullWidth: true,
                    isLoading: state is PhoneAuthOtpRequesting,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
