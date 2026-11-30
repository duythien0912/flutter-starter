import 'package:shorebird_code_push/shorebird_code_push.dart';

import '../entities/patch_action.dart';
import '../entities/patch_config.dart';
import '../entities/patch_severity.dart';

class ResolvePatchActionUseCase {
  const ResolvePatchActionUseCase();

  PatchAction call({
    required PatchConfig config,
    required UpdateStatus status,
    required Patch? currentPatch,
  }) {
    if (config.minPatch <= 0) return const PatchActionNoop();

    return switch (status) {
      UpdateStatus.unavailable ||
      UpdateStatus.upToDate =>
        const PatchActionNoop(),
      UpdateStatus.outdated => const PatchActionDownload(),
      UpdateStatus.restartRequired => _promptFor(config, currentPatch),
    };
  }

  PatchAction _promptFor(PatchConfig config, Patch? currentPatch) {
    if (config.severity == PatchSeverity.silent) return const PatchActionNoop();

    final currentNumber = currentPatch?.number ?? 0;

    return currentNumber >= config.minPatch
        ? const PatchActionNoop()
        : PatchActionPrompt(config.severity);
  }
}
