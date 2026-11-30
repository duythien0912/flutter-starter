import 'dart:async';

import 'package:shorebird_code_push/shorebird_code_push.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';
import 'package:app_starter/features/code_push/data/datasources/app_restarter.dart';
import 'package:app_starter/features/code_push/data/datasources/patch_config_remote_datasource.dart';
import 'package:app_starter/features/code_push/data/datasources/patch_restart_tracker.dart';
import 'package:app_starter/features/code_push/data/datasources/shorebird_code_push_datasource.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_config.dart';
import 'package:app_starter/features/code_push/domain/usecases/resolve_patch_action_usecase.dart';
import 'package:app_starter/features/code_push/presentation/cubit/code_push_cubit.dart';

import '../../analytics/helpers/recording_analytics_repo.dart';

export '../../analytics/helpers/recording_analytics_repo.dart'
    show RecordingAnalyticsRepo;

class FakeShorebird implements ShorebirdCodePushDatasource {
  FakeShorebird({
    this.available = true,
    this.status = UpdateStatus.outdated,
    this.currentPatch,
    this.nextPatch,
    this.updateError,
    this.updateGate,
    this.readPatchError,
    this.readNextPatchError,
    this.stagesOnUpdate = true,
  });

  /// Whether a successful [update] stages the patch and flips [status] to
  /// [UpdateStatus.restartRequired], as the real SDK does. The prompt half of
  /// the flow keys off exactly that transition, so faking it away would test a
  /// device that cannot exist.
  bool stagesOnUpdate;

  bool available;
  UpdateStatus status;
  Patch? currentPatch;
  Patch? nextPatch;
  Object? updateError;

  /// When set, both patch reads throw it — models the SDK failing to read the
  /// patch numbers off disk.
  Object? readPatchError;

  /// When set, only [readNextPatch] throws it — the current patch still reads,
  /// so the flow reaches the prompt with an unreadable staged number.
  Object? readNextPatchError;

  /// When set, [update] parks on this completer instead of finishing right
  /// away, so a test can interleave user actions with an in-flight download.
  Completer<void>? updateGate;

  int updateCalls = 0;

  @override
  bool get isAvailable => available;

  @override
  Future<UpdateStatus> checkForUpdate() async => status;

  @override
  Future<Patch?> readCurrentPatch() async {
    if (readPatchError != null) throw readPatchError!;
    return currentPatch;
  }

  @override
  Future<Patch?> readNextPatch() async {
    if (readPatchError != null) throw readPatchError!;
    if (readNextPatchError != null) throw readNextPatchError!;
    return nextPatch;
  }

  @override
  Future<void> update() async {
    updateCalls++;
    if (updateGate != null) await updateGate!.future;
    if (updateError != null) throw updateError!;
    if (stagesOnUpdate) {
      status = UpdateStatus.restartRequired;
      nextPatch ??= Patch(number: (currentPatch?.number ?? 0) + 1);
    }
  }
}

class FakePatchConfig implements PatchConfigRemoteDatasource {
  FakePatchConfig(this.config);

  /// Mutable so a test can model RC changing severity mid-session.
  PatchConfig config;

  @override
  PatchConfig read() => config;
}

class FakeAppRestarter implements AppRestarter {
  FakeAppRestarter({
    this.succeeds = true,
    this.canRestart = true,
    this.error,
  });

  /// Whether a restart succeeds once attempted.
  bool succeeds;

  /// When set, [restart] throws it instead of returning — models a
  /// MissingPluginException, which restart_app's Dart wrapper does not map to
  /// a RestartResult.
  Object? error;

  /// Whether this fake "device" can relaunch itself at all — false models
  /// iOS, where the user has to close and reopen the app.
  @override
  bool canRestart;

  int restartCalls = 0;

  @override
  Future<bool> restart() async {
    restartCalls++;
    if (error != null) throw error!;
    return canRestart && succeeds;
  }
}

/// In-memory stand-in for the SharedPreferences-backed tracker.
class FakeRestartTracker implements PatchRestartTracker {
  FakeRestartTracker({this.transition, this.error, this.writeError});

  String? transition;

  /// When set, every call throws it — models SharedPreferences being
  /// unreadable or unwritable on the device.
  Object? error;

  /// When set, only writes throw it — models the harder case where reads
  /// still work, so nothing upstream can infer that the device is unable to
  /// remember a restart attempt.
  Object? writeError;

  @override
  Future<String?> attemptedTransition() async {
    if (error != null) throw error!;
    return transition;
  }

  @override
  Future<void> markAttempted(String value) async {
    if (error != null) throw error!;
    if (writeError != null) throw writeError!;
    transition = value;
  }

  @override
  Future<void> clear() async {
    if (error != null) throw error!;
    transition = null;
  }
}

CodePushCubit buildCodePushCubit({
  required FakeShorebird shorebird,
  required PatchConfig config,
  required RecordingAnalyticsRepo analytics,
  AppEventBus? bus,
  FakeAppRestarter? restarter,
  FakeRestartTracker? restartTracker,
  FakePatchConfig? patchConfig,
  Duration? downloadTimeout,
  Duration? downloadRetryCooldown,
  DateTime Function()? clock,
}) {
  return CodePushCubit(
    shorebird: shorebird,
    patchConfig: patchConfig ?? FakePatchConfig(config),
    resolver: const ResolvePatchActionUseCase(),
    eventBus: bus ?? AppEventBus(),
    trackEvent: TrackEventUseCase(repository: analytics),
    restarter: restarter ?? FakeAppRestarter(),
    restartTracker: restartTracker ?? FakeRestartTracker(),
    // Long enough that no other test trips it, short enough to assert on.
    downloadTimeout: downloadTimeout ?? const Duration(minutes: 5),
    // Mirrors the production default, so a test that re-evaluates after a
    // failure sees the same throttling a real device would.
    downloadRetryCooldown: downloadRetryCooldown ?? const Duration(minutes: 30),
    clock: clock ?? DateTime.now,
  );
}

/// Hand-cranked clock, so cooldown tests never wait on the wall clock.
class FakeClock {
  DateTime _now = DateTime.utc(2026, 1, 1);

  /// Pass as `clock: myClock.read`.
  DateTime read() => _now;

  void advance(Duration by) => _now = _now.add(by);
}
