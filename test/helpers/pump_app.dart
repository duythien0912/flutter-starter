import 'package:app_starter/core/theme/app_theme.dart';
import 'package:app_starter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

const kVi = Locale('vi');
const kEn = Locale('en');

/// Phone frame used by widget tests and previews.
const kPhone = Size(390, 844);
const kSmallPhone = Size(360, 640);

/// The app shell without the router: theme, l10n and ScreenUtil.
///
/// Use it for a widget that needs `AppLocalizations`, `.fw/.sp` sizing or a
/// Material ancestor. [home] is wrapped in a [Scaffold] unless [useScaffold] is
/// false.
Widget buildTestApp(
  Widget home, {
  Locale locale = kVi,
  bool useScaffold = true,
  List<BlocProvider> providers = const [],
}) {
  Widget child = useScaffold ? Scaffold(body: home) : home;
  if (providers.isNotEmpty) {
    child = MultiBlocProvider(providers: providers, child: child);
  }
  return ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, __) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: withTestFont(AppTheme.lightTheme),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

/// Sets the test surface to [size] at [pixelRatio] and restores it afterwards.
void setTestSurface(
  WidgetTester tester, {
  Size size = kPhone,
  double pixelRatio = 1.0,
}) {
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);
}

/// Pumps [home] inside [buildTestApp] on a phone-sized surface.
Future<void> pumpApp(
  WidgetTester tester,
  Widget home, {
  Locale locale = kVi,
  Size size = kPhone,
  bool useScaffold = true,
  List<BlocProvider> providers = const [],
}) async {
  setTestSurface(tester, size: size);
  await tester.pumpWidget(
    buildTestApp(
      home,
      locale: locale,
      useScaffold: useScaffold,
      providers: providers,
    ),
  );
  await tester.pump();
}
