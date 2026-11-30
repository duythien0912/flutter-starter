import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// One screen or component to render in the gallery.
///
/// Add an entry to `registry.dart` and run `make previews`. The runner renders
/// it in vi and en, on a 390x844 and a 360x640 phone, and fails on any overflow
/// or exception.
class PreviewEntry {
  const PreviewEntry(
    this.name,
    this.builder, {
    this.group = 'Shared UI',
    this.frameHeight,
    this.scaffold = true,
    this.prepare,
    this.interact,
  });

  /// Unique, human readable. Also the file name (slugified).
  final String name;

  /// Section in the gallery.
  final String group;

  final WidgetBuilder builder;

  /// Overrides the device height. Use it for small components so the PNG is not
  /// a mostly empty full-screen frame.
  final double? frameHeight;

  /// When true (default) the runner wraps the widget in a Scaffold with the
  /// app background. Pass false when the builder returns its own Scaffold, for
  /// example a page with an app bar.
  final bool scaffold;

  /// Runs before the widget is pumped. Fake platform channels or DI here and
  /// register their cleanup with `addTearDown`.
  final FutureOr<void> Function(WidgetTester tester)? prepare;

  /// Runs after the first render settles, for state a page keeps itself: type
  /// into a field, tap a button, open a sheet. The runner settles again after.
  final Future<void> Function(WidgetTester tester)? interact;

  String get slug => name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}
