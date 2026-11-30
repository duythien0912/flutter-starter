import 'dart:async';

import 'package:app_starter/shared/cubits/safe_cubit.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

import '../../../../core/events/app_event_bus.dart';
import '../../../../core/services/sentry_config.dart';
import '../../../analytics/domain/constants/analytics_events.dart';
import '../../../analytics/domain/usecases/track_event_usecase.dart';
import '../../data/datasources/app_restarter.dart';
import '../../data/datasources/patch_config_remote_datasource.dart';
import '../../data/datasources/patch_restart_tracker.dart';
import '../../data/datasources/shorebird_code_push_datasource.dart';
import '../../domain/entities/patch_action.dart';
import '../../domain/entities/patch_restart_affordance.dart';
import '../../domain/entities/patch_severity.dart';
import '../../domain/usecases/resolve_patch_action_usecase.dart';
import 'code_push_state.dart';

class CodePushCubit extends SafeCubit<CodePushState> {
  CodePushCubit({
    required ShorebirdCodePushDatasource shorebird,
    required PatchConfigRemoteDatasource patchConfig,
    required ResolvePatchActionUseCase resolver,
    required AppEventBus eventBus,
    required TrackEventUseCase trackEvent,
    required AppRestarter restarter,
    required PatchRestartTracker restartTracker,
    Duration downloadTimeout = const Duration(seconds: 15),
    Duration downloadRetryCooldown = const Duration(minutes: 30),
    DateTime Function() clock = DateTime.now,
  })  : _shorebird = shorebird,
        _patchConfig = patchConfig,
        _resolver = resolver,
        _trackEvent = trackEvent,
        _restarter = restarter,
        _restartTracker = restartTracker,
        _downloadTimeout = downloadTimeout,
        _downloadRetryCooldown = downloadRetryCooldown,
        _clock = clock,
        super(const CodePushIdle()) {
    _configUpdatedSub =
        eventBus.on<RemoteConfigUpdatedEvent>().listen((_) => evaluate());
  }

  final ShorebirdCodePushDatasource _shorebird;
  final PatchConfigRemoteDatasource _patchConfig;
  final ResolvePatchActionUseCase _resolver;
  final TrackEventUseCase _trackEvent;
  final AppRestarter _restarter;
  final PatchRestartTracker _restartTracker;

  // The SDK has no timeout of its own; this keeps a stalled download from parking the in-flight guard.
  final Duration _downloadTimeout;

  // Spares the user's data: evaluate() runs on every resume.
  final Duration _downloadRetryCooldown;

  final DateTime Function() _clock;

  late final StreamSubscription<RemoteConfigUpdatedEvent> _configUpdatedSub;

  bool _recommendedDismissed = false;

  DateTime? _lastDownloadFailure;

  Future<void>? _downloadInFlight;

  int? _promptPatchNumber;

  // Never throws: callers use unawaited(), so an escaping error would have nowhere to go.
  Future<void> evaluate() async {
    try {
      await _evaluate();
    } catch (e) {
      SentryConfig.addBreadcrumb(
        'code_push: evaluate failed',
        category: 'code_push',
        level: SentryLevel.warning,
        data: {'error': '$e'},
      );
    }
  }

  Future<void> _evaluate() async {
    if (state is! CodePushIdle) return;
    if (!_shorebird.isAvailable) return;

    final config = _patchConfig.read();
    SentryConfig.addBreadcrumb(
      'code_push: resolved config',
      category: 'code_push',
      data: {'severity': config.severity.name, 'min_patch': config.minPatch},
    );

    final status = await _shorebird.checkForUpdate();
    final currentPatch = await _shorebird.readCurrentPatch();
    final action = _resolver(
      config: config,
      status: status,
      currentPatch: currentPatch,
    );

    SentryConfig.addBreadcrumb(
      'code_push: resolved action',
      category: 'code_push',
      data: {'action': action.runtimeType.toString(), 'status': status.name},
    );

    switch (action) {
      case PatchActionNoop():
        if (status == UpdateStatus.upToDate) await _restartTracker.clear();
      case PatchActionDownload():
        unawaited(_download());
      case PatchActionPrompt(:final severity):
        if (severity == PatchSeverity.recommended && _recommendedDismissed) {
          return;
        }
        _promptPatchNumber = await _stagedPatchNumber();
        _onPromptViewed(severity);
        emit(
          CodePushReadyToRestart(
            severity,
            affordance: await _affordanceForPendingRestart(),
          ),
        );
    }
  }

  void dismiss() {
    final severity = switch (state) {
      CodePushReadyToRestart(:final severity) => severity,
      CodePushIdle() => null,
    };
    if (severity == PatchSeverity.recommended) _recommendedDismissed = true;
    _track(AnalyticsEvents.patchPromptDismiss, {
      AnalyticsParams.patchNumber: _promptPatchNumber,
      if (severity != null) AnalyticsParams.severity: severity.name,
    });
    emit(const CodePushIdle());
  }

  Future<void> restartNow() async {
    final current = state;
    if (current is! CodePushReadyToRestart) return;

    final transition = await _pendingTransition();
    var recorded = true;
    try {
      await _restartTracker.markAttempted(transition);
    } catch (e) {
      recorded = false;
      SentryConfig.addBreadcrumb(
        'code_push: could not record the restart attempt',
        category: 'code_push',
        level: SentryLevel.warning,
        data: {'error': '$e', 'transition': transition},
      );
    }

    _track(AnalyticsEvents.patchPromptRestartClick, {
      AnalyticsParams.patchNumber: _promptPatchNumber,
      AnalyticsParams.severity: current.severity.name,
    });

    try {
      if (await _restarter.restart()) return; // The process is on its way out.

      SentryConfig.addBreadcrumb(
        'code_push: no working restart path, asking the user to relaunch',
        category: 'code_push',
        level: SentryLevel.warning,
      );
    } catch (e) {
      SentryConfig.addBreadcrumb(
        'code_push: restart attempt failed, asking the user to relaunch',
        category: 'code_push',
        level: SentryLevel.warning,
        data: {'error': '$e'},
      );
    }

    emit(
      CodePushReadyToRestart(
        current.severity,
        affordance: recorded
            ? PatchRestartAffordance.manual
            : PatchRestartAffordance.stalled,
      ),
    );
  }

  // Never throws: these numbers only feed stalled-detection.
  Future<String> _pendingTransition() async {
    try {
      final current = await _shorebird.readCurrentPatch();
      final next = await _shorebird.readNextPatch();
      return '${current?.number ?? 0}->${next?.number ?? 0}';
    } catch (e) {
      SentryConfig.addBreadcrumb(
        'code_push: patch numbers unreadable',
        category: 'code_push',
        level: SentryLevel.warning,
        data: {'error': '$e'},
      );
      return 'unreadable';
    }
  }

  Future<PatchRestartAffordance> _affordanceForPendingRestart() async {
    final pending = await _pendingTransition();
    try {
      if (await _restartTracker.attemptedTransition() == pending) {
        SentryConfig.addBreadcrumb(
          'code_push: restart did not apply the patch',
          category: 'code_push',
          level: SentryLevel.warning,
          data: {'transition': pending},
        );
        return PatchRestartAffordance.stalled;
      }

      if (!_restarter.canRestart) {
        await _restartTracker.markAttempted(pending);
        return PatchRestartAffordance.manual;
      }
    } catch (e) {
      SentryConfig.addBreadcrumb(
        'code_push: restart bookkeeping unavailable, not blocking',
        category: 'code_push',
        level: SentryLevel.warning,
        data: {'error': '$e'},
      );
      return PatchRestartAffordance.stalled;
    }

    return PatchRestartAffordance.auto;
  }

  // Silent by design: a download that cannot land costs the user nothing.
  Future<void> _download() async {
    if (_downloadInFlight != null || _downloadCoolingDown()) return;

    _downloadInFlight = _runDownload();
    try {
      await _downloadInFlight;
    } finally {
      _downloadInFlight = null;
    }
  }

  Future<void> _runDownload() async {
    var timedOut = false;
    try {
      await _shorebird.update().timeout(
        _downloadTimeout,
        onTimeout: () {
          timedOut = true;
          throw UpdateException(
            message: 'Patch download exceeded '
                '${_downloadTimeout.inSeconds}s.',
            reason: UpdateFailureReason.downloadFailed,
          );
        },
      );

      _lastDownloadFailure = null;

      final patchNumber = await _stagedPatchNumber();
      _track(AnalyticsEvents.patchDownloadComplete, {
        AnalyticsParams.patchNumber: patchNumber,
      });
      SentryConfig.addBreadcrumb(
        'code_push: patch downloaded',
        category: 'code_push',
        data: {'patch_number': patchNumber},
      );

      await _evaluate();
    } on UpdateException catch (e) {
      _onDownloadFailed(e.reason, e.message, timedOut: timedOut);
    } catch (e) {
      _onDownloadFailed(UpdateFailureReason.unknown, '$e');
    }
  }

  void _onDownloadFailed(
    UpdateFailureReason reason,
    String message, {
    bool timedOut = false,
  }) {
    _lastDownloadFailure = _clock();
    _track(AnalyticsEvents.patchDownloadFail, {
      AnalyticsParams.severity: _patchConfig.read().severity.name,
      AnalyticsParams.failReason: timedOut
          ? AnalyticsFailReasons.timeout
          : reason == UpdateFailureReason.downloadFailed
              ? AnalyticsFailReasons.networkError
              : AnalyticsFailReasons.serverError,
      AnalyticsParams.failType: AnalyticsFailTypes.systemError,
    });
    SentryConfig.addBreadcrumb(
      'code_push: update failed',
      category: 'code_push',
      level: SentryLevel.warning,
      data: {'reason': reason.name, 'message': message, 'timed_out': timedOut},
    );
  }

  Future<int?> _stagedPatchNumber() async {
    try {
      return (await _shorebird.readNextPatch())?.number;
    } catch (_) {
      return null;
    }
  }

  bool _downloadCoolingDown() {
    final last = _lastDownloadFailure;
    if (last == null) return false;
    final elapsed = _clock().difference(last);
    if (elapsed.isNegative) return false;
    return elapsed < _downloadRetryCooldown;
  }

  void _onPromptViewed(PatchSeverity severity) {
    _track(AnalyticsEvents.patchPromptView, {
      AnalyticsParams.patchNumber: _promptPatchNumber,
      AnalyticsParams.severity: severity.name,
    });
  }

  void _track(String eventName, Map<String, dynamic> attributes) {
    attributes.removeWhere((_, value) => value == null);
    unawaited(
      _trackEvent(
        TrackEventParams(eventName: eventName, attributes: attributes),
      ).catchError((Object e) {
        SentryConfig.addBreadcrumb(
          'code_push: analytics dropped',
          category: 'code_push',
          level: SentryLevel.warning,
          data: {'event': eventName, 'error': '$e'},
        );
      }),
    );
  }

  @override
  Future<void> close() {
    _configUpdatedSub.cancel();
    return super.close();
  }
}
