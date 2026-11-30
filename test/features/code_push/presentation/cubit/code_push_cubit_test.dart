import 'dart:async';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import 'package:app_starter/core/events/app_event_bus.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_config.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_restart_affordance.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_severity.dart';
import 'package:app_starter/features/code_push/presentation/cubit/code_push_cubit.dart';
import 'package:app_starter/features/code_push/presentation/cubit/code_push_state.dart';

import '../../helpers/code_push_fakes.dart';

void main() {
  // The download half. Its defining property is that nothing it does — land,
  // fail, stall, or repeat — ever reaches the user, because there is no patch
  // on disk yet to ask them about.
  group('evaluate — download', () {
    test('SDK unavailable → stays idle, never calls update', () async {
      final shorebird = FakeShorebird(available: false);
      final analytics = RecordingAnalyticsRepo();
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: analytics,
      );

      await cubit.evaluate();

      expect(cubit.state, isA<CodePushIdle>());
      expect(shorebird.updateCalls, 0);
      expect(analytics.events, isEmpty);
      await cubit.close();
    });

    test('upToDate → idle, nothing fetched', () async {
      final shorebird = FakeShorebird(status: UpdateStatus.upToDate);
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
      );

      await cubit.evaluate();
      expect(cubit.state, isA<CodePushIdle>());
      expect(shorebird.updateCalls, 0);
      await cubit.close();
    });

    test('outdated fetches at every severity, silent included', () async {
      for (final severity in PatchSeverity.values) {
        final shorebird = FakeShorebird(status: UpdateStatus.outdated);
        final cubit = buildCodePushCubit(
          shorebird: shorebird,
          config: PatchConfig(severity: severity, minPatch: 4),
          analytics: RecordingAnalyticsRepo(),
        );

        await cubit.evaluate();
        await pumpEventQueue();

        expect(shorebird.updateCalls, 1, reason: severity.name);
        await cubit.close();
      }
    });

    test('no min_patch → nothing is fetched, at any severity', () async {
      // The whole feature is off without a floor, and off means the user's
      // data is never spent: not a quieter prompt, no download at all. This is
      // also the state PatchConfig.fallback lands in, so a device that cannot
      // read Remote Config fetches nothing.
      for (final severity in PatchSeverity.values) {
        final shorebird = FakeShorebird(status: UpdateStatus.outdated);
        final analytics = RecordingAnalyticsRepo();
        final cubit = buildCodePushCubit(
          shorebird: shorebird,
          config: PatchConfig(severity: severity, minPatch: 0),
          analytics: analytics,
        );

        await cubit.evaluate();
        await pumpEventQueue();

        expect(shorebird.updateCalls, 0, reason: severity.name);
        expect(cubit.state, isA<CodePushIdle>(), reason: severity.name);
        expect(analytics.events, isEmpty, reason: severity.name);
        await cubit.close();
      }
    });

    test('no min_patch → a staged patch is left alone', () async {
      // RC's only lever over a patch already on disk. It still boots on the
      // next launch, but we stop asking the user to hurry it along.
      final shorebird = FakeShorebird(
        status: UpdateStatus.restartRequired,
        currentPatch: const Patch(number: 3),
        nextPatch: const Patch(number: 4),
      );
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 0),
        analytics: RecordingAnalyticsRepo(),
      );

      await cubit.evaluate();
      await pumpEventQueue();

      expect(cubit.state, isA<CodePushIdle>());
      await cubit.close();
    });

    test('a critical download that lands goes straight on to the prompt',
        () async {
      final shorebird = FakeShorebird(
        status: UpdateStatus.outdated,
        nextPatch: const Patch(number: 7),
      );
      final analytics = RecordingAnalyticsRepo();
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: analytics,
      );

      await cubit.evaluate();
      await pumpEventQueue();

      // No waiting for the next resume: the patch is on disk, so the same
      // decision now resolves to a prompt instead of a download.
      expect(cubit.state, isA<CodePushReadyToRestart>());
      expect(shorebird.updateCalls, 1);
      expect(
        analytics.events.map((e) => e.key),
        containsAll([
          AnalyticsEvents.patchDownloadComplete,
          AnalyticsEvents.patchPromptView,
        ]),
      );
      await cubit.close();
    });

    test('a failed critical download shows the user nothing at all', () async {
      final shorebird = FakeShorebird(
        status: UpdateStatus.outdated,
        updateError: const UpdateException(
          message: 'network down',
          reason: UpdateFailureReason.downloadFailed,
        ),
      );
      final analytics = RecordingAnalyticsRepo();
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: analytics,
      );

      await cubit.evaluate();
      await pumpEventQueue();

      // There is nothing on disk to apply, so there is nothing to ask for.
      expect(cubit.state, isA<CodePushIdle>());
      final failed = analytics.events
          .firstWhere((e) => e.key == AnalyticsEvents.patchDownloadFail);
      expect(failed.value, {
        AnalyticsParams.screenName: 'system',
        AnalyticsParams.severity: 'critical',
        AnalyticsParams.failReason: AnalyticsFailReasons.networkError,
        AnalyticsParams.failType: AnalyticsFailTypes.systemError,
      });
      expect(
        analytics.events.map((e) => e.key),
        isNot(contains(AnalyticsEvents.patchPromptView)),
      );
      await cubit.close();
    });

    test('a download that never lands shows the user nothing either', () async {
      // Parked forever: models a stalled connection, where update() neither
      // completes nor throws.
      final shorebird = FakeShorebird(
        status: UpdateStatus.outdated,
        updateGate: Completer<void>(),
      );
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
        downloadTimeout: const Duration(milliseconds: 20),
      );

      await cubit.evaluate();
      expect(cubit.state, isA<CodePushIdle>());

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(cubit.state, isA<CodePushIdle>());
      await cubit.close();
    });

    test('a stalled download does not stack up another on the next resume',
        () async {
      // The state stays idle for the whole fetch, so the re-entry guard cannot
      // see it — only the in-flight guard stops a second concurrent update().
      final shorebird = FakeShorebird(
        status: UpdateStatus.outdated,
        updateGate: Completer<void>(),
      );
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
      );

      await cubit.evaluate();
      await cubit.evaluate();
      await cubit.evaluate();
      await pumpEventQueue();

      expect(shorebird.updateCalls, 1);
      await cubit.close();
    });

    test('the timeout releases the in-flight guard for a later patch',
        () async {
      final gate = Completer<void>();
      final shorebird = FakeShorebird(
        status: UpdateStatus.outdated,
        updateGate: gate,
      );
      final clock = FakeClock();
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
        downloadTimeout: const Duration(milliseconds: 20),
        clock: clock.read,
      );

      await cubit.evaluate();
      await Future<void>.delayed(const Duration(milliseconds: 40));

      // Without the timeout the guard would still be held by the parked call
      // and nothing would ever be fetched again this session.
      gate.complete();
      shorebird.updateGate = null;
      clock.advance(const Duration(minutes: 31));
      await cubit.evaluate();
      await pumpEventQueue();

      expect(shorebird.updateCalls, 2);
      expect(cubit.state, isA<CodePushReadyToRestart>());
      await cubit.close();
    });
  });

  // Purely a data-cost guard now: a failed download is invisible either way,
  // so this only stops us re-fetching megabytes on every foreground resume.
  group('evaluate — download analytics', () {
    test('a download that times out is reported as timeout', () async {
      final analytics = RecordingAnalyticsRepo();
      final cubit = buildCodePushCubit(
        shorebird: FakeShorebird(
          status: UpdateStatus.outdated,
          updateGate: Completer<void>(),
        ),
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: analytics,
        downloadTimeout: const Duration(milliseconds: 20),
      );

      await cubit.evaluate();
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(
        analytics
            .named(AnalyticsEvents.patchDownloadFail)
            .single?[AnalyticsParams.failReason],
        AnalyticsFailReasons.timeout,
      );
      await cubit.close();
    });

    test('a landed download sends patch_download_complete with its number',
        () async {
      final analytics = RecordingAnalyticsRepo();
      final cubit = buildCodePushCubit(
        shorebird: FakeShorebird(
          status: UpdateStatus.outdated,
          nextPatch: const Patch(number: 7),
        ),
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: analytics,
      );

      await cubit.evaluate();
      await pumpEventQueue();

      expect(analytics.named(AnalyticsEvents.patchDownloadComplete), [
        {AnalyticsParams.screenName: 'system', AnalyticsParams.patchNumber: 7},
      ]);
      await cubit.close();
    });
  });

  group('evaluate — download cooldown', () {
    FakeShorebird failingShorebird() => FakeShorebird(
          status: UpdateStatus.outdated,
          updateError: const UpdateException(
            reason: UpdateFailureReason.downloadFailed,
            message: 'no network',
          ),
        );

    test('resumes after a failure do not re-download', () async {
      final shorebird = failingShorebird();
      final clock = FakeClock();
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
        clock: clock.read,
      );
      addTearDown(cubit.close);

      await cubit.evaluate();
      await pumpEventQueue();

      for (var resume = 0; resume < 3; resume++) {
        clock.advance(const Duration(minutes: 5));
        await cubit.evaluate();
        await pumpEventQueue();
        expect(cubit.state, isA<CodePushIdle>(), reason: 'resume $resume');
      }
      expect(shorebird.updateCalls, 1);
    });

    test('the fetch resumes once the cooldown expires', () async {
      final shorebird = failingShorebird();
      final clock = FakeClock();
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
        clock: clock.read,
      );
      addTearDown(cubit.close);

      await cubit.evaluate();
      await pumpEventQueue();

      clock.advance(const Duration(minutes: 31));
      shorebird.updateError = null;
      await cubit.evaluate();
      await pumpEventQueue();

      expect(shorebird.updateCalls, 2);
      expect(cubit.state, isA<CodePushReadyToRestart>());
    });

    test('a success clears the cooldown for a later patch', () async {
      final shorebird = FakeShorebird(status: UpdateStatus.outdated);
      final clock = FakeClock();
      final cubit = buildCodePushCubit(
        shorebird: shorebird,
        config: const PatchConfig(severity: PatchSeverity.silent, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
        clock: clock.read,
      );
      addTearDown(cubit.close);

      // Fail once, then succeed well inside the cooldown window.
      shorebird.updateError = const UpdateException(
        reason: UpdateFailureReason.downloadFailed,
        message: 'flaky',
      );
      await cubit.evaluate();
      await pumpEventQueue();
      expect(shorebird.updateCalls, 1);

      clock.advance(const Duration(minutes: 31));
      shorebird.updateError = null;
      await cubit.evaluate();
      await pumpEventQueue();
      expect(shorebird.updateCalls, 2);

      // A new patch a minute later — still inside the *original* window, which
      // the success must have torn up.
      shorebird
        ..status = UpdateStatus.outdated
        ..updateError = const UpdateException(
          reason: UpdateFailureReason.downloadFailed,
          message: 'flaky again',
        );
      clock.advance(const Duration(minutes: 1));
      await cubit.evaluate();
      await pumpEventQueue();

      expect(shorebird.updateCalls, 3);
    });
  });

  // The prompt half. Only ever reached for a patch already on disk, which is
  // why every overlay it produces is backed by something real.
  group('evaluate — prompt', () {
    CodePushCubit stagedCubit({
      required PatchSeverity severity,
      int minPatch = 4,
      FakePatchConfig? patchConfig,
      FakeShorebird? shorebird,
      RecordingAnalyticsRepo? analytics,
    }) {
      return buildCodePushCubit(
        shorebird: shorebird ??
            FakeShorebird(
              status: UpdateStatus.restartRequired,
              currentPatch: const Patch(number: 3),
              nextPatch: const Patch(number: 4),
            ),
        config: PatchConfig(severity: severity, minPatch: minPatch),
        patchConfig: patchConfig,
        analytics: analytics ?? RecordingAnalyticsRepo(),
      );
    }

    test('critical + staged → prompt, without re-fetching', () async {
      final shorebird = FakeShorebird(
        status: UpdateStatus.restartRequired,
        currentPatch: const Patch(number: 3),
        nextPatch: const Patch(number: 4),
      );
      final cubit = stagedCubit(
        severity: PatchSeverity.critical,
        shorebird: shorebird,
      );

      await cubit.evaluate();

      expect(cubit.state, isA<CodePushReadyToRestart>());
      // Re-running update() on a staged patch would report a download that
      // never happened, on every resume until the app restarts.
      expect(shorebird.updateCalls, 0);
      await cubit.close();
    });

    test('the prompt view carries the staged patch number and severity',
        () async {
      final analytics = RecordingAnalyticsRepo();
      final cubit = stagedCubit(
        severity: PatchSeverity.recommended,
        analytics: analytics,
      );

      await cubit.evaluate();
      await pumpEventQueue();

      expect(analytics.named(AnalyticsEvents.patchPromptView), [
        {
          AnalyticsParams.patchNumber: 4,
          AnalyticsParams.severity: 'recommended',
        },
      ]);
      await cubit.close();
    });

    test('Later sends patch_prompt_dismiss with the patch number', () async {
      final analytics = RecordingAnalyticsRepo();
      final cubit = stagedCubit(
        severity: PatchSeverity.recommended,
        analytics: analytics,
      );

      await cubit.evaluate();
      cubit.dismiss();
      await pumpEventQueue();

      expect(analytics.named(AnalyticsEvents.patchPromptDismiss), [
        {
          AnalyticsParams.patchNumber: 4,
          AnalyticsParams.severity: 'recommended',
        },
      ]);
      await cubit.close();
    });

    test('an unreadable patch number is left out, not sent as -1', () async {
      final analytics = RecordingAnalyticsRepo();
      final shorebird = FakeShorebird(
        status: UpdateStatus.restartRequired,
        currentPatch: const Patch(number: 3),
        nextPatch: const Patch(number: 4),
      );
      final cubit = stagedCubit(
        severity: PatchSeverity.critical,
        shorebird: shorebird,
        analytics: analytics,
      );
      shorebird.readNextPatchError = Exception('disk');

      await cubit.evaluate();
      await pumpEventQueue();

      final viewed = analytics.named(AnalyticsEvents.patchPromptView);
      expect(viewed, hasLength(1));
      expect(viewed.single!.containsKey(AnalyticsParams.patchNumber), isFalse);
      await cubit.close();
    });

    test('silent never prompts, however staged the patch is', () async {
      final analytics = RecordingAnalyticsRepo();
      final cubit = stagedCubit(
        severity: PatchSeverity.silent,
        analytics: analytics,
      );

      await cubit.evaluate();

      expect(cubit.state, isA<CodePushIdle>());
      expect(analytics.events, isEmpty);
      await cubit.close();
    });

    test('a user at or above min_patch is left alone', () async {
      final analytics = RecordingAnalyticsRepo();
      final cubit = stagedCubit(
        severity: PatchSeverity.critical,
        minPatch: 3,
        analytics: analytics,
      );

      await cubit.evaluate();

      expect(cubit.state, isA<CodePushIdle>());
      expect(
        analytics.events.map((e) => e.key),
        isNot(contains(AnalyticsEvents.patchPromptView)),
      );
      await cubit.close();
    });

    test('evaluate is a no-op while a prompt is already showing', () async {
      final shorebird = FakeShorebird(
        status: UpdateStatus.restartRequired,
        currentPatch: const Patch(number: 3),
        nextPatch: const Patch(number: 4),
      );
      final cubit = stagedCubit(
        severity: PatchSeverity.critical,
        shorebird: shorebird,
      );

      await cubit.evaluate();
      expect(cubit.state, isA<CodePushReadyToRestart>());

      await cubit.evaluate();
      expect(cubit.state, isA<CodePushReadyToRestart>());
      expect(shorebird.updateCalls, 0);
      await cubit.close();
    });

    test('recommended + Later stays closed for the session', () async {
      final cubit = stagedCubit(severity: PatchSeverity.recommended);

      await cubit.evaluate();
      expect(cubit.state, isA<CodePushReadyToRestart>());

      cubit.dismiss();
      expect(cubit.state, isA<CodePushIdle>());

      await cubit.evaluate();
      expect(cubit.state, isA<CodePushIdle>());
      await cubit.close();
    });

    test('escaping a stalled critical patch does not silence later prompts',
        () async {
      // The only way out of a critical overlay: the restart has proven not to
      // apply the patch. That is an escape hatch, not an opt-out.
      final patchConfig = FakePatchConfig(
        const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
      );
      final cubit = buildCodePushCubit(
        shorebird: FakeShorebird(
          status: UpdateStatus.restartRequired,
          currentPatch: const Patch(number: 3),
          nextPatch: const Patch(number: 4),
        ),
        config: patchConfig.config,
        patchConfig: patchConfig,
        analytics: RecordingAnalyticsRepo(),
        restartTracker: FakeRestartTracker(transition: '3->4'),
      );

      await cubit.evaluate();
      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.stalled,
      );

      cubit.dismiss();
      expect(cubit.state, isA<CodePushIdle>());

      await cubit.evaluate();
      expect(cubit.state, isA<CodePushReadyToRestart>());
      await cubit.close();
    });

    test('an unreadable tracker degrades to escapable, never to blocking',
        () async {
      // We cannot prove the restart works, and that uncertainty must not
      // resolve to an overlay the user has no way out of.
      final cubit = buildCodePushCubit(
        shorebird: FakeShorebird(
          status: UpdateStatus.restartRequired,
          currentPatch: const Patch(number: 3),
          nextPatch: const Patch(number: 4),
        ),
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
        restartTracker: FakeRestartTracker(error: Exception('prefs gone')),
      );

      await cubit.evaluate();

      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.stalled,
      );
      await cubit.close();
    });
  });

  group('restart', () {
    CodePushCubit readyCubit({
      required FakeAppRestarter restarter,
      required FakeRestartTracker tracker,
      PatchSeverity severity = PatchSeverity.critical,
      FakeShorebird? shorebird,
      RecordingAnalyticsRepo? analytics,
    }) {
      return buildCodePushCubit(
        shorebird: shorebird ??
            FakeShorebird(
              status: UpdateStatus.restartRequired,
              currentPatch: const Patch(number: 3),
              nextPatch: const Patch(number: 4),
            ),
        config: PatchConfig(severity: severity, minPatch: 4),
        analytics: analytics ?? RecordingAnalyticsRepo(),
        restarter: restarter,
        restartTracker: tracker,
      );
    }

    test(
        'records the attempt before restarting, so a killed process still '
        'leaves a trace', () async {
      final restarter = FakeAppRestarter();
      final tracker = FakeRestartTracker();
      final cubit = readyCubit(restarter: restarter, tracker: tracker);

      await cubit.evaluate();
      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.auto,
      );

      await cubit.restartNow();

      expect(restarter.restartCalls, 1);
      expect(tracker.transition, '3->4');
      await cubit.close();
    });

    test('Restart sends patch_prompt_restart_click with the patch number',
        () async {
      final analytics = RecordingAnalyticsRepo();
      final cubit = readyCubit(
        restarter: FakeAppRestarter(),
        tracker: FakeRestartTracker(),
        analytics: analytics,
      );

      await cubit.evaluate();
      await cubit.restartNow();
      await pumpEventQueue();

      expect(analytics.named(AnalyticsEvents.patchPromptRestartClick), [
        {AnalyticsParams.patchNumber: 4, AnalyticsParams.severity: 'critical'},
      ]);
      await cubit.close();
    });

    test('a restart that cannot run falls back to manual instructions',
        () async {
      final restarter = FakeAppRestarter(succeeds: false);
      final tracker = FakeRestartTracker();
      final cubit = readyCubit(restarter: restarter, tracker: tracker);

      await cubit.evaluate();
      await cubit.restartNow();

      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.manual,
      );
      await cubit.close();
    });

    test('a restart that throws falls back to manual instructions too',
        () async {
      // restart_app only maps PlatformException to a RestartResult, so a
      // MissingPluginException comes straight back out at us. Left unhandled it
      // would leave a critical overlay with a button that does nothing.
      final restarter = FakeAppRestarter(
        error: MissingPluginException('No implementation found for restart'),
      );
      final cubit = readyCubit(
        restarter: restarter,
        tracker: FakeRestartTracker(),
      );

      await cubit.evaluate();
      await cubit.restartNow();

      expect(restarter.restartCalls, 1);
      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.manual,
      );
      await cubit.close();
    });

    test(
        'a restart attempt we could not record degrades to escapable, not to '
        'manual instructions', () async {
      // Manual instructions are a promise that one relaunch ends this, and
      // that promise is only kept if the next launch can read back the
      // attempt. Reads still work here, so nothing else would notice that the
      // device cannot remember it: without this the next launch would offer
      // the same failing button, and the one after that, forever.
      final restarter = FakeAppRestarter(succeeds: false);
      final tracker = FakeRestartTracker(
        writeError: MissingPluginException('No implementation found for set'),
      );
      final cubit = readyCubit(restarter: restarter, tracker: tracker);

      await cubit.evaluate();
      await cubit.restartNow();

      // The restart was still attempted — a broken tracker must not be what
      // stops a patch from landing.
      expect(restarter.restartCalls, 1);
      expect(tracker.transition, isNull);
      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.stalled,
      );
      await cubit.close();
    });

    test('analytics that throws does not cost the user their restart',
        () async {
      final restarter = FakeAppRestarter();
      final tracker = FakeRestartTracker();
      final cubit = readyCubit(
        restarter: restarter,
        tracker: tracker,
        analytics: RecordingAnalyticsRepo(error: StateError('sink is down')),
      );

      await cubit.evaluate();
      await cubit.restartNow();

      expect(restarter.restartCalls, 1);
      expect(tracker.transition, '3->4');
      await cubit.close();
    });

    test('analytics that hangs does not park the restart behind it', () async {
      // Guards the reason these events are fire-and-forget: the user is
      // staring at a blocking overlay waiting for this tap to do something,
      // so nothing may await a dispatch that never returns.
      final gate = Completer<void>();
      addTearDown(gate.complete);
      final restarter = FakeAppRestarter();
      final cubit = readyCubit(
        restarter: restarter,
        tracker: FakeRestartTracker(),
        analytics: RecordingAnalyticsRepo(gate: gate),
      );

      await cubit.evaluate();
      await cubit.restartNow();

      expect(restarter.restartCalls, 1);
      await cubit.close();
    });

    test('unreadable patch numbers do not cost the user their restart',
        () async {
      final shorebird = FakeShorebird(
        status: UpdateStatus.restartRequired,
        currentPatch: const Patch(number: 3),
        nextPatch: const Patch(number: 4),
      );
      final restarter = FakeAppRestarter();
      final tracker = FakeRestartTracker();
      final cubit = readyCubit(
        shorebird: shorebird,
        restarter: restarter,
        tracker: tracker,
      );

      await cubit.evaluate();
      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.auto,
      );

      // The reads start failing between the overlay appearing and the tap.
      shorebird.readPatchError = const ReadPatchException(message: 'boom');
      await cubit.restartNow();

      // The transition is only bookkeeping, so the restart still goes ahead —
      // recorded under a stable key so a repeat failure compares equal.
      expect(restarter.restartCalls, 1);
      expect(tracker.transition, 'unreadable');
      await cubit.close();
    });

    test('the same pending transition after a restart is reported as stalled',
        () async {
      // Previous launch already asked for a restart of 3->4, yet here we are
      // again with 3->4 still pending: it never booted.
      final cubit = readyCubit(
        restarter: FakeAppRestarter(),
        tracker: FakeRestartTracker(transition: '3->4'),
      );

      await cubit.evaluate();

      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.stalled,
      );
      await cubit.close();
    });

    test('a different pending transition is a fresh patch, not a stall',
        () async {
      final cubit = readyCubit(
        restarter: FakeAppRestarter(),
        tracker: FakeRestartTracker(transition: '1->2'),
      );

      await cubit.evaluate();

      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.auto,
      );
      await cubit.close();
    });

    test('a platform that cannot relaunch itself never offers the button',
        () async {
      // iOS: no App Store-safe way to end the process, so the overlay must go
      // straight to "close and reopen" rather than to a button that fails.
      final restarter = FakeAppRestarter(canRestart: false);
      final tracker = FakeRestartTracker();
      final cubit = readyCubit(restarter: restarter, tracker: tracker);

      await cubit.evaluate();

      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.manual,
      );
      expect(restarter.restartCalls, 0);
      // Recorded even though we never restarted — nothing of ours runs once
      // the user relaunches, so this is the only chance to leave a trace.
      expect(tracker.transition, '3->4');
      await cubit.close();
    });

    test('a freshly downloaded patch never offers a button either', () async {
      // Same platform constraint, other entry point: the patch is discovered
      // and downloaded in this session rather than already staged.
      final restarter = FakeAppRestarter(canRestart: false);
      final tracker = FakeRestartTracker();
      final cubit = buildCodePushCubit(
        shorebird: FakeShorebird(
          status: UpdateStatus.outdated,
          currentPatch: const Patch(number: 3),
          nextPatch: const Patch(number: 4),
        ),
        config: const PatchConfig(
          severity: PatchSeverity.critical,
          minPatch: 4,
        ),
        analytics: RecordingAnalyticsRepo(),
        restarter: restarter,
        restartTracker: tracker,
      );

      await cubit.evaluate();
      // The fetch is fire-and-forget now, so the prompt lands a turn later.
      await pumpEventQueue();

      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.manual,
      );
      expect(restarter.restartCalls, 0);
      expect(tracker.transition, '3->4');
      await cubit.close();
    });

    test('a manual relaunch that did not apply the patch degrades to stalled',
        () async {
      // Second launch on iOS: the user did close and reopen, yet 3->4 is
      // still pending. Critical must stop blocking (see PatchRestartAffordance).
      final cubit = readyCubit(
        restarter: FakeAppRestarter(canRestart: false),
        tracker: FakeRestartTracker(transition: '3->4'),
      );

      await cubit.evaluate();

      expect(
        (cubit.state as CodePushReadyToRestart).affordance,
        PatchRestartAffordance.stalled,
      );
      await cubit.close();
    });

    test('reaching upToDate clears the recorded attempt', () async {
      final tracker = FakeRestartTracker(transition: '3->4');
      final cubit = buildCodePushCubit(
        shorebird: FakeShorebird(status: UpdateStatus.upToDate),
        config: const PatchConfig(
          severity: PatchSeverity.critical,
          minPatch: 4,
        ),
        analytics: RecordingAnalyticsRepo(),
        restartTracker: tracker,
      );

      await cubit.evaluate();

      expect(tracker.transition, isNull);
      await cubit.close();
    });

    test('restartNow is a no-op unless a patch is staged', () async {
      final restarter = FakeAppRestarter();
      final cubit = buildCodePushCubit(
        shorebird: FakeShorebird(status: UpdateStatus.upToDate),
        config: const PatchConfig(
          severity: PatchSeverity.critical,
          minPatch: 4,
        ),
        analytics: RecordingAnalyticsRepo(),
        restarter: restarter,
      );

      await cubit.evaluate();
      await cubit.restartNow();

      expect(restarter.restartCalls, 0);
      await cubit.close();
    });
  });

  test('RemoteConfigUpdatedEvent triggers evaluate', () async {
    final bus = AppEventBus();
    final shorebird = FakeShorebird(status: UpdateStatus.upToDate);
    final cubit = buildCodePushCubit(
      shorebird: shorebird,
      config: const PatchConfig(
        severity: PatchSeverity.critical,
        minPatch: 4,
      ),
      analytics: RecordingAnalyticsRepo(),
      bus: bus,
    );

    bus.fire(const RemoteConfigUpdatedEvent());
    await Future<void>.delayed(Duration.zero);

    // Cubit ran evaluate() and settled on idle for upToDate.
    expect(cubit.state, isA<CodePushIdle>());
    await cubit.close();
  });
}
