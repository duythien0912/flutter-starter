import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/features/app_update/presentation/widgets/force_update_overlay.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:app_starter/features/app_update/presentation/widgets/update_dialog.dart';

import '../analytics/helpers/recording_analytics_repo.dart';

Future<void> _pump(WidgetTester tester) => tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, __) => MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // Empty store URL: the button tap is tracked but opens nothing.
        home: const ForceUpdateOverlay(storeUrl: ''),
      ),
    ));

void main() {
  testWidgets('showing the overlay sends app_update_view once', (tester) async {
    final analytics = await registerRecordingAnalytics();
    await _pump(tester);
    await tester.pump();
    await _pump(tester); // A rebuild is not a new view.

    expect(analytics.named('app_update_view'), [
      {'is_forced': true},
    ]);
  });

  testWidgets('Cập nhật sends app_update_click', (tester) async {
    final analytics = await registerRecordingAnalytics();
    await _pump(tester);

    await tester.tap(find.byKey(UpdateDialogKeys.primary));
    await tester.pump();

    expect(analytics.named('app_update_click'), [
      {'is_forced': true},
    ]);
  });
}
