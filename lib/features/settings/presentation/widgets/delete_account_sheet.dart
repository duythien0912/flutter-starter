import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:app_starter/features/settings/presentation/cubit/delete_account_cubit.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/shared/styles/color.dart';
import 'package:app_starter/shared/styles/figma_scale.dart';
import 'package:app_starter/shared/styles/text_style.dart';
import 'package:app_starter/shared/utils/toast_utils.dart';
import 'package:app_starter/shared/widgets/accent_pill_button.dart';
import 'package:app_starter/shared/widgets/w_sheet.dart';

abstract final class DeleteAccountKeys {
  static const input = 'delete-account-input';
  static const confirm = 'delete-account-confirm';
}

Future<void> showDeleteAccountSheet(
  BuildContext context, {
  required AuthCubit authCubit,
}) {
  final l10n = AppLocalizations.of(context)!;
  return showWSheet<void>(
    context: context,
    title: l10n.settingsDeleteAccount,
    child: BlocProvider(
      create: (_) => getIt<DeleteAccountCubit>(),
      child: _DeleteAccountBody(authCubit: authCubit),
    ),
  );
}

class _DeleteAccountBody extends StatefulWidget {
  const _DeleteAccountBody({required this.authCubit});

  final AuthCubit authCubit;

  @override
  State<_DeleteAccountBody> createState() => _DeleteAccountBodyState();
}

class _DeleteAccountBodyState extends State<_DeleteAccountBody> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocConsumer<DeleteAccountCubit, DeleteAccountState>(
      listener: (context, state) async {
        if (state is DeleteAccountFailure) {
          ToastUtils.showError(state.message);
        } else if (state is DeleteAccountSuccess) {
          context.pop();
          await widget.authCubit.logout();
        }
      },
      builder: (context, state) {
        final busy = state is DeleteAccountInProgress;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.settingsDeleteAccountMessage,
              style: WTextStyle.bodyMedium.figma
                  .copyWith(color: WColors.neutral50),
            ),
            SizedBox(height: 16.fw),
            Semantics(
              identifier: DeleteAccountKeys.input,
              child: TextField(
                controller: _controller,
                enabled: !busy,
                minLines: 3,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: l10n.settingsDeleteAccountHint,
                ),
              ),
            ),
            SizedBox(height: 16.fw),
            Semantics(
              identifier: DeleteAccountKeys.confirm,
              button: true,
              container: true,
              child: AccentPillButton(
                label: l10n.settingsDeleteAccountConfirm,
                variant: AccentPillVariant.filled,
                busy: busy,
                onPressed: () =>
                    context.read<DeleteAccountCubit>().submit(_controller.text),
              ),
            ),
          ],
        );
      },
    );
  }
}
