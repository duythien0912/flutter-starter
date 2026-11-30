@Tags(['previews'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_fonts.dart';
import 'gallery_writer.dart';
import 'registry.dart';

/// Renders every entry in `registry.dart` to `build/previews/` and builds
/// `index.html` and `composite.png`. Run it with `make previews`.
///
/// This is tooling: it loops over entries on purpose. Product tests do not.
const _locales = [kVi, kEn];
const _devices = [kPhone, kSmallPhone];
const _pixelRatio = 2.0;

void main() {
  final outDir = Directory('build/previews');
  final results = <PreviewResult>[];

  setUpAll(() async {
    await loadTestFonts();
    if (outDir.existsSync()) outDir.deleteSync(recursive: true);
    outDir.createSync(recursive: true);
  });

  for (final entry in previewEntries) {
    for (final device in _devices) {
      for (final locale in _locales) {
        final size = Size(device.width, entry.frameHeight ?? device.height);
        final label = '${size.width.toInt()}x${size.height.toInt()}';

        testWidgets(
          'Given the "${entry.name}" preview in ${locale.languageCode} on a $label phone, '
          'when it renders, then it raises no overflow or exception and a PNG is written.',
          (tester) async {
            final key = GlobalKey();
            final file = '${entry.slug}__${locale.languageCode}_$label.png';
            final result = PreviewResult(
              entry: entry,
              locale: locale.languageCode,
              width: size.width,
              height: size.height,
              file: file,
            );
            results.add(result);

            setTestSurface(tester, size: size);
            await entry.prepare?.call(tester);
            await tester.pumpWidget(
              RepaintBoundary(
                key: key,
                child: buildTestApp(
                  Builder(builder: entry.builder),
                  locale: locale,
                  useScaffold: entry.scaffold,
                ),
              ),
            );
            await _settle(tester);
            if (entry.interact case final interact?) {
              await interact(tester);
              await _settle(tester);
            }

            final bytes = await tester.runAsync(() async {
              final boundary = key.currentContext!.findRenderObject()
                  as RenderRepaintBoundary;
              final image = await boundary.toImage(pixelRatio: _pixelRatio);
              final data =
                  await image.toByteData(format: ui.ImageByteFormat.png);
              image.dispose();
              return data!.buffer.asUint8List();
            });
            File('${outDir.path}/$file').writeAsBytesSync(bytes!);

            final exception = tester.takeException();
            if (exception != null) {
              result.error =
                  exception.toString().split('\n').take(6).join('\n');
              fail(
                  '${entry.name} ($label, ${locale.languageCode}): $exception');
            }
          },
        );
      }
    }
  }

  testWidgets(
    'Given every preview was rendered, when the gallery is built, '
    'then index.html and composite.png are written.',
    (tester) async {
      await tester.runAsync(() => writeComposite(outDir, results));
      writeGalleryHtml(outDir, results, hasComposite: true);
      expect(File('${outDir.path}/index.html').existsSync(), isTrue);
      expect(File('${outDir.path}/composite.png').existsSync(), isTrue);
      // ignore: avoid_print
      print('Gallery: ${File('${outDir.path}/index.html').absolute.path}');
    },
  );
}

/// Lets async asset loads (SVG, fonts) finish, then advances animations a
/// fixed time. `pumpAndSettle` would never return with shimmer or a spinner.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}
