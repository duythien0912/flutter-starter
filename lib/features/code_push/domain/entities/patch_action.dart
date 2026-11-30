import 'package:equatable/equatable.dart';

import 'patch_severity.dart';

sealed class PatchAction extends Equatable {
  const PatchAction();

  @override
  List<Object?> get props => [];
}

final class PatchActionNoop extends PatchAction {
  const PatchActionNoop();
}

final class PatchActionDownload extends PatchAction {
  const PatchActionDownload();
}

final class PatchActionPrompt extends PatchAction {
  const PatchActionPrompt(this.severity);

  final PatchSeverity severity;

  @override
  List<Object?> get props => [severity];
}
