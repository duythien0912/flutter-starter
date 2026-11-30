import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/profile/presentation/widgets/logout_dialog.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/recording_analytics_repo.dart';

late List<bool> _results;
late RecordingAnalyticsRepo _analytics;

Future<void> _openDialog(WidgetTester tester) async {
  _results = [];
  _analytics = await registerRecordingAnalytics();
  setTestSurface(tester);
  await tester.pumpWidget(buildTestApp(
    Builder(
      builder: (context) => TextButton(
        onPressed: () async => _results.add(await showLogoutDialog(context)),
        child: const Text('open'),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  group('Given the logout dialog is open,', () {
    testWidgets('then the sign-out dialog view is tracked.', (tester) async {
      await _openDialog(tester);

      expect(_analytics.named(AnalyticsEvents.dialogView), [
        {AnalyticsParams.dialogName: 'sign-out'}
      ]);
    });

    testWidgets('then the card shows with confirm and back buttons.',
        (tester) async {
      await _openDialog(tester);

      expect(find.byKey(LogoutDialogKeys.card), findsOneWidget);
      expect(find.byKey(LogoutDialogKeys.confirmButton), findsOneWidget);
      expect(find.byKey(LogoutDialogKeys.backButton), findsOneWidget);
    });

    testWidgets('when confirm is tapped, then it resolves true.',
        (tester) async {
      await _openDialog(tester);

      await tester.tap(find.byKey(LogoutDialogKeys.confirmButton));
      await tester.pumpAndSettle();

      expect(_results, [true]);
    });

    testWidgets('when confirm is tapped, then the dialog is gone.',
        (tester) async {
      await _openDialog(tester);

      await tester.tap(find.byKey(LogoutDialogKeys.confirmButton));
      await tester.pumpAndSettle();

      expect(find.byType(LogoutDialog), findsNothing);
    });

    testWidgets('when back is tapped, then it resolves false.', (tester) async {
      await _openDialog(tester);

      await tester.tap(find.byKey(LogoutDialogKeys.backButton));
      await tester.pumpAndSettle();

      expect(_results, [false]);
    });

    testWidgets('when the barrier is tapped, then it resolves false.',
        (tester) async {
      await _openDialog(tester);

      await tester.tapAt(const Offset(195, 10));
      await tester.pumpAndSettle();

      expect(_results, [false]);
    });
  });
}
