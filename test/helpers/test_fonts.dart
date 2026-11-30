import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

bool _loaded = false;

/// Loads real fonts so rendered text is readable instead of Ahem squares.
///
/// Roboto is the Material default on Android, which is what flutter_test uses,
/// so no `fontFamily` has to be set anywhere in the app. See [withTestFont] for
/// the one place the tests need it. Fonts come from the Flutter SDK
/// cache (`FLUTTER_ROOT`), or from `test/fixtures/fonts/` when you bundle them.
Future<void> loadTestFonts() async {
  if (_loaded) return;
  _loaded = true;

  final dirs = <String>[
    'test/fixtures/fonts',
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      '$root/bin/cache/artifacts/material_fonts',
  ];

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    var added = 0;
    for (final file in files) {
      for (final dir in dirs) {
        final path = File('$dir/$file');
        if (path.existsSync()) {
          final bytes = path.readAsBytesSync();
          loader.addFont(Future.value(ByteData.sublistView(bytes)));
          added++;
          break;
        }
      }
    }
    if (added > 0) await loader.load();
  }

  const roboto = [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Italic.ttf',
  ];
  await load('Roboto', roboto);

  await load('MaterialIcons', const ['MaterialIcons-Regular.otf']);
}

const _testFamily = 'Roboto';

/// Returns [theme] with Roboto set on the text styles a component theme
/// replaces outright.
///
/// A TextStyle with no `fontFamily` uses the system font on a device, but the
/// test engine falls back to Ahem squares. Plain `Text` is fine because it
/// inherits the family from the text theme, but a themed button label or app
/// bar title replaces that default. Only tests use this; the app sets no family.
ThemeData withTestFont(ThemeData theme) {
  ButtonStyle? button(ButtonStyle? style) {
    if (style == null) return null;
    return style.copyWith(
      textStyle: WidgetStateProperty.resolveWith((states) {
        final base = style.textStyle?.resolve(states);
        return base?.copyWith(fontFamily: _testFamily);
      }),
    );
  }

  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamily: _testFamily),
    primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: _testFamily),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: button(theme.elevatedButtonTheme.style),
    ),
    textButtonTheme: TextButtonThemeData(
      style: button(theme.textButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button(theme.outlinedButtonTheme.style),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: button(theme.filledButtonTheme.style),
    ),
    appBarTheme: theme.appBarTheme.copyWith(
      titleTextStyle:
          theme.appBarTheme.titleTextStyle?.copyWith(fontFamily: _testFamily),
    ),
  );
}
