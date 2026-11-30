import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../app_update/presentation/widgets/update_dialog.dart';
import '../../domain/entities/patch_restart_affordance.dart';
import '../../domain/entities/patch_severity.dart';
import '../cubit/code_push_cubit.dart';
import '../cubit/code_push_state.dart';

class CodePushOverlay extends StatelessWidget {
  const CodePushOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CodePushCubit, CodePushState>(
      builder: (context, state) {
        return switch (state) {
          CodePushIdle() => const SizedBox.shrink(),
          CodePushReadyToRestart(:final severity, :final affordance) =>
            _CodePushSurface(severity: severity, affordance: affordance),
        };
      },
    );
  }
}

class _CodePushSurface extends StatelessWidget {
  const _CodePushSurface({required this.severity, required this.affordance});

  final PatchSeverity severity;
  final PatchRestartAffordance affordance;

  bool get _blocking =>
      severity == PatchSeverity.critical &&
      affordance != PatchRestartAffordance.stalled;

  bool get _manualRestart => affordance != PatchRestartAffordance.auto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<CodePushCubit>();

    final title = severity == PatchSeverity.critical
        ? l10n.codePushCriticalTitle
        : l10n.codePushRecommendedTitle;
    final message = _manualRestart
        ? l10n.codePushManualRestartMessage
        : severity == PatchSeverity.critical
            ? l10n.codePushCriticalMessage
            : l10n.codePushRecommendedMessage;

    return UpdateDialog(
      title: title,
      message: message,
      primary: _manualRestart
          ? null
          : UpdateDialogAction(
              label: l10n.codePushRestartButton,
              onPressed: cubit.restartNow,
            ),
      secondary: _blocking
          ? null
          : UpdateDialogAction(
              label: l10n.codePushLaterButton,
              onPressed: cubit.dismiss,
            ),
      blocking: _blocking,
    );
  }
}
