import 'dart:convert';
import 'dart:io';

/// Reads `test/fixtures/<name>` as text. flutter test runs from the project root.
String readFixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

/// Reads `test/fixtures/<name>` and decodes it as JSON.
dynamic readFixtureJson(String name) => jsonDecode(readFixture(name));
