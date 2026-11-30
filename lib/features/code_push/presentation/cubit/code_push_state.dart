import 'package:equatable/equatable.dart';

import '../../domain/entities/patch_restart_affordance.dart';
import '../../domain/entities/patch_severity.dart';

sealed class CodePushState extends Equatable {
  const CodePushState();

  @override
  List<Object?> get props => [];
}

final class CodePushIdle extends CodePushState {
  const CodePushIdle();
}

final class CodePushReadyToRestart extends CodePushState {
  const CodePushReadyToRestart(
    this.severity, {
    this.affordance = PatchRestartAffordance.auto,
  });

  final PatchSeverity severity;

  final PatchRestartAffordance affordance;

  @override
  List<Object?> get props => [severity, affordance];
}
