import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'preview_entry.dart';

/// One rendered PNG (or a failed attempt) of a preview.
class PreviewResult {
  PreviewResult({
    required this.entry,
    required this.locale,
    required this.width,
    required this.height,
    required this.file,
    this.error,
  });

  final PreviewEntry entry;
  final String locale;
  final double width;
  final double height;
  final String file;
  String? error;

  String get deviceLabel => '${width.toInt()}x${height.toInt()}';
}

/// Writes `index.html` next to the PNGs.
void writeGalleryHtml(Directory dir, List<PreviewResult> results,
    {required bool hasComposite}) {
  const esc = HtmlEscape();
  final groups = <String, List<PreviewEntry>>{};
  for (final r in results) {
    final list = groups.putIfAbsent(r.entry.group, () => []);
    if (!list.contains(r.entry)) list.add(r.entry);
  }
  final failed = results.where((r) => r.error != null).length;

  final b = StringBuffer()
    ..writeln('<!doctype html><html><head><meta charset="utf-8">')
    ..writeln(
        '<meta name="viewport" content="width=device-width,initial-scale=1">')
    ..writeln('<title>Widget previews</title><style>')
    ..writeln('''
body{font-family:-apple-system,Segoe UI,Roboto,sans-serif;margin:0;background:#f5f7fa;color:#0f172a}
header{padding:24px 32px;background:#fff;border-bottom:1px solid #e2e8f0;position:sticky;top:0;z-index:1}
h1{margin:0 0 4px;font-size:20px} h2{margin:32px 32px 8px;font-size:16px;color:#475569}
.meta{color:#64748b;font-size:13px} a{color:#4f46e5}
.card{background:#fff;border:1px solid #e2e8f0;border-radius:12px;margin:12px 32px;padding:16px}
.card h3{margin:0 0 12px;font-size:15px} .row{display:flex;gap:16px;overflow-x:auto;align-items:flex-start}
figure{margin:0;flex:none} figcaption{font-size:12px;color:#64748b;margin-bottom:6px}
img{border:1px solid #e2e8f0;border-radius:8px;display:block;max-height:640px;width:auto}
.fail{color:#b91c1c;font-size:13px;white-space:pre-wrap;margin:8px 0}
.ok{color:#15803d}.bad{color:#b91c1c;font-weight:600}
''')
    ..writeln('</style></head><body><header><h1>Widget previews</h1>')
    ..writeln(
        '<div class="meta">${groups.values.expand((e) => e).length} previews, ${results.length} renders, '
        '<span class="${failed == 0 ? 'ok' : 'bad'}">$failed failed</span>'
        '${hasComposite ? ' &middot; <a href="composite.png">composite.png</a>' : ''}</div></header>');

  groups.forEach((group, entries) {
    b.writeln('<h2>${esc.convert(group)}</h2>');
    for (final entry in entries) {
      final mine = results.where((r) => r.entry == entry).toList();
      b.writeln('<div class="card"><h3>${esc.convert(entry.name)}</h3>');
      for (final r in mine.where((r) => r.error != null)) {
        b.writeln(
            '<div class="fail">${r.locale} ${r.deviceLabel}: ${esc.convert(r.error!)}</div>');
      }
      b.writeln('<div class="row">');
      for (final r in mine) {
        b.writeln(
            '<figure><figcaption>${r.locale} &middot; ${r.deviceLabel}</figcaption>'
            '<a href="${r.file}"><img loading="lazy" src="${r.file}" alt="${esc.convert(entry.name)}"></a></figure>');
      }
      b.writeln('</div></div>');
    }
  });
  b.writeln('</body></html>');
  File('${dir.path}/index.html').writeAsStringSync(b.toString());
}

/// Stacks the 390-wide vi and en renders of every preview into one PNG at 1x.
/// Long lists wrap into extra columns so the image stays under GPU limits.
Future<void> writeComposite(Directory dir, List<PreviewResult> results) async {
  const cellGap = 20.0;
  const labelHeight = 28.0;
  const maxColumnHeight = 12000.0;

  final entries = <PreviewEntry>[];
  for (final r in results) {
    if (!entries.contains(r.entry)) entries.add(r.entry);
  }

  PreviewResult? pick(PreviewEntry e, String locale) {
    for (final r in results) {
      if (r.entry == e && r.locale == locale && r.width == 390) return r;
    }
    return null;
  }

  final cells = <({PreviewEntry entry, double height})>[
    for (final e in entries)
      (
        entry: e,
        height: (pick(e, 'vi')?.height ?? 0) + labelHeight + cellGap,
      ),
  ];

  const cellWidth = 390.0 * 2 + cellGap * 3;
  final columns = <List<({PreviewEntry entry, double height})>>[[]];
  var used = 0.0;
  for (final cell in cells) {
    if (used + cell.height > maxColumnHeight && columns.last.isNotEmpty) {
      columns.add([]);
      used = 0;
    }
    columns.last.add(cell);
    used += cell.height;
  }

  double columnHeight(List<({PreviewEntry entry, double height})> c) =>
      c.fold(0.0, (sum, cell) => sum + cell.height);
  final totalHeight =
      columns.map(columnHeight).fold(0.0, (a, b) => a > b ? a : b);
  final totalWidth = cellWidth * columns.length;

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, totalWidth, totalHeight),
    ui.Paint()..color = const ui.Color(0xFFF5F7FA),
  );

  for (var c = 0; c < columns.length; c++) {
    var y = 0.0;
    for (final cell in columns[c]) {
      final x0 = c * cellWidth;
      final painter = TextPainter(
        text: TextSpan(
          text: cell.entry.name,
          style: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: ui.Color(0xFF334155),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: cellWidth - cellGap * 2);
      painter.paint(canvas, ui.Offset(x0 + cellGap, y + 4));
      y += labelHeight;

      var x = x0 + cellGap;
      for (final locale in const ['vi', 'en']) {
        final r = pick(cell.entry, locale);
        if (r != null) {
          final bytes = File('${dir.path}/${r.file}').readAsBytesSync();
          final codec = await ui.instantiateImageCodec(bytes);
          final image = (await codec.getNextFrame()).image;
          canvas.drawImageRect(
            image,
            ui.Rect.fromLTWH(
                0, 0, image.width.toDouble(), image.height.toDouble()),
            ui.Rect.fromLTWH(x, y, r.width, r.height),
            ui.Paint()..filterQuality = ui.FilterQuality.high,
          );
          image.dispose();
          codec.dispose();
        }
        x += 390 + cellGap;
      }
      y += cell.height - labelHeight;
    }
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(totalWidth.ceil(), totalHeight.ceil());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File('${dir.path}/composite.png')
      .writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
  picture.dispose();
}
