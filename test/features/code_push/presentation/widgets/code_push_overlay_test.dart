import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_config.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_severity.dart';
import 'package:app_starter/features/code_push/presentation/cubit/code_push_cubit.dart';
import 'package:app_starter/features/code_push/presentation/cubit/code_push_state.dart';
import 'package:app_starter/features/code_push/presentation/widgets/code_push_overlay.dart';
import 'package:app_starter/features/app_update/presentation/widgets/update_dialog.dart';
import 'package:app_starter/l10n/app_localizations.dart';

import '../../helpers/code_push_fakes.dart';

Widget _harness(CodePushCubit cubit, {double textScale = 1.0, Locale? locale}) {
  return ScreenUtilInit(
    designSize: const Size(375, 812),
    child: MaterialApp(
      locale: locale ?? const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: BlocProvider.value(
        value: cubit,
        child: const CodePushOverlay(),
      ),
    ),
  );
}

/// English copy, so assertions read as what the user actually sees.
const _later = 'Later';
const _restart = 'Restart now';
const _manual =
    'Please close the app completely and reopen it to finish updating.';

void main() {
  Future<void> pumpOverlay(WidgetTester tester, CodePushCubit cubit) async {
    // Deliberately the default 800x600 window, where ScreenUtil inflates every
    // `.sp` ~2.1x against the 375-wide design size. The card absorbs it by
    // scrolling its copy, so every test here doubles as a check that it does.
    await tester.pumpWidget(_harness(cubit));
  }

  /// A patch already on disk — the only situation the overlay ever renders in.
  CodePushCubit stagedCubit({
    required PatchSeverity severity,
    FakeAppRestarter? restarter,
    FakeRestartTracker? restartTracker,
  }) {
    return buildCodePushCubit(
      shorebird: FakeShorebird(
        status: UpdateStatus.restartRequired,
        currentPatch: const Patch(number: 3),
        nextPatch: const Patch(number: 4),
      ),
      config: PatchConfig(severity: severity, minPatch: 4),
      analytics: RecordingAnalyticsRepo(),
      restarter: restarter,
      restartTracker: restartTracker,
    );
  }

  testWidgets('a download in flight renders nothing', (tester) async {
    // The defining property of the redesign: fetching is invisible. There is
    // no spinner to show and no error to report, so the app stays usable.
    final gate = Completer<void>();
    final cubit = buildCodePushCubit(
      // Parked mid-download, which under the old design was a blocking
      // spinner the user could not escape for the whole 15s.
      shorebird: FakeShorebird(
        status: UpdateStatus.outdated,
        updateGate: gate,
      ),
      config: const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
      analytics: RecordingAnalyticsRepo(),
    );
    addTearDown(cubit.close);

    await cubit.evaluate();
    await pumpOverlay(tester, cubit);

    expect(find.byType(UpdateDialog), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Land it: the overlay appears only now, for a patch that exists.
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(_restart), findsOneWidget);
  });

  testWidgets('a download that fails renders nothing either', (tester) async {
    final cubit = buildCodePushCubit(
      shorebird: FakeShorebird(
        status: UpdateStatus.outdated,
        updateError: const UpdateException(
          reason: UpdateFailureReason.downloadFailed,
          message: 'no network',
        ),
      ),
      config: const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
      analytics: RecordingAnalyticsRepo(),
    );
    addTearDown(cubit.close);

    // Overlay first, then let the fire-and-forget fetch settle under the
    // tester's clock — pumpEventQueue would never advance it here.
    await pumpOverlay(tester, cubit);
    await cubit.evaluate();
    await tester.pumpAndSettle();

    expect(cubit.state, isA<CodePushIdle>());
    expect(find.byType(UpdateDialog), findsNothing);
  });

  testWidgets('idle renders nothing', (tester) async {
    final cubit = buildCodePushCubit(
      shorebird: FakeShorebird(status: UpdateStatus.upToDate),
      config: const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
      analytics: RecordingAnalyticsRepo(),
    );
    addTearDown(cubit.close);

    await cubit.evaluate();
    await pumpOverlay(tester, cubit);

    expect(find.byType(UpdateDialog), findsNothing);
    expect(find.text(_later), findsNothing);
  });

  group('recommended is always escapable', () {
    testWidgets('offers Restart alongside Later', (tester) async {
      final cubit = stagedCubit(severity: PatchSeverity.recommended);
      addTearDown(cubit.close);

      await cubit.evaluate();
      await pumpOverlay(tester, cubit);

      expect(find.text(_restart), findsOneWidget);
      expect(find.text(_later), findsOneWidget);

      await tester.tap(find.text(_later));
      await tester.pumpAndSettle();
      expect(cubit.state, isA<CodePushIdle>());
    });

    testWidgets('offers Later even when only a manual relaunch works',
        (tester) async {
      final cubit = stagedCubit(
        severity: PatchSeverity.recommended,
        restarter: FakeAppRestarter(canRestart: false),
      );
      addTearDown(cubit.close);

      await cubit.evaluate();
      await pumpOverlay(tester, cubit);

      expect(find.text(_manual), findsOneWidget);
      expect(find.text(_restart), findsNothing);
      expect(find.text(_later), findsOneWidget);
    });
  });

  group('critical blocks, because the patch is already on disk', () {
    testWidgets('restart is the only way forward', (tester) async {
      final cubit = stagedCubit(severity: PatchSeverity.critical);
      addTearDown(cubit.close);

      await cubit.evaluate();
      await pumpOverlay(tester, cubit);

      expect(find.text(_restart), findsOneWidget);
      expect(find.text(_later), findsNothing);
    });

    testWidgets('a patch downloaded this session blocks the same way',
        (tester) async {
      // Other entry point, same end state: fetched quietly just now rather
      // than staged by a previous launch.
      final cubit = buildCodePushCubit(
        shorebird: FakeShorebird(
          status: UpdateStatus.outdated,
          currentPatch: const Patch(number: 3),
        ),
        config:
            const PatchConfig(severity: PatchSeverity.critical, minPatch: 4),
        analytics: RecordingAnalyticsRepo(),
      );
      addTearDown(cubit.close);

      await pumpOverlay(tester, cubit);
      await cubit.evaluate();
      await tester.pumpAndSettle();

      expect(cubit.state, isA<CodePushReadyToRestart>());
      expect(find.text(_restart), findsOneWidget);
      expect(find.text(_later), findsNothing);
    });

    testWidgets('a stalled patch lets even a critical overlay be dismissed',
        (tester) async {
      // The previous launch already asked for a restart of 3->4 and it is
      // still pending, so blocking here would brick the app.
      final cubit = stagedCubit(
        severity: PatchSeverity.critical,
        restartTracker: FakeRestartTracker(transition: '3->4'),
      );
      addTearDown(cubit.close);

      await cubit.evaluate();
      await pumpOverlay(tester, cubit);

      expect(find.text(_manual), findsOneWidget);
      expect(find.text(_restart), findsNothing);
      expect(find.text(_later), findsOneWidget);

      await tester.tap(find.text(_later));
      await tester.pumpAndSettle();
      expect(cubit.state, isA<CodePushIdle>());
    });
  });

  testWidgets('a failed restart swaps the button for instructions',
      (tester) async {
    final cubit = stagedCubit(
      severity: PatchSeverity.critical,
      restarter: FakeAppRestarter(succeeds: false),
    );
    addTearDown(cubit.close);

    await cubit.evaluate();
    await pumpOverlay(tester, cubit);
    expect(find.text(_restart), findsOneWidget);

    await tester.tap(find.text(_restart));
    await tester.pumpAndSettle();

    // No button that can't work, and copy that says what to do instead.
    expect(find.text(_restart), findsNothing);
    expect(find.text(_manual), findsOneWidget);
  });

  group('the way out stays on screen', () {
    // A dismissible overlay whose only escape is clipped past the bottom edge
    // is an undismissible one. The card must give way, never the buttons.
    for (final (label, size, scale, locale) in [
      (
        'a small phone at the largest OS font scale',
        const Size(320, 480),
        2.0,
        Locale('en')
      ),
      (
        'the longest copy we ship, in Vietnamese',
        const Size(320, 480),
        1.6,
        Locale('vi')
      ),
    ]) {
      testWidgets(label, (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final cubit = stagedCubit(
          severity: PatchSeverity.recommended,
          // Manual instructions: the longest string in the flow, and the case
          // with no Restart button to fall back on.
          restarter: FakeAppRestarter(canRestart: false),
        );
        addTearDown(cubit.close);

        await cubit.evaluate();
        await tester.pumpWidget(
          _harness(cubit, textScale: scale, locale: locale),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'overflowed');

        final later = find.byKey(UpdateDialogKeys.secondary);
        expect(later, findsOneWidget);

        // Hit-testable, not merely present: laid out inside the viewport and
        // reachable by a real tap.
        final rect = tester.getRect(later);
        expect(rect.bottom, lessThanOrEqualTo(size.height));
        expect(rect.top, greaterThanOrEqualTo(0));

        await tester.tap(later);
        await tester.pumpAndSettle();
        expect(cubit.state, isA<CodePushIdle>());
      });
    }
  });
}
