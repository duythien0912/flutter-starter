import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_config.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_severity.dart';

void main() {
  group('PatchConfig.fromRawJson', () {
    test('parses a valid critical config', () {
      final config = PatchConfig.fromRawJson(
        '{"severity":"critical","min_patch":4}',
      );
      expect(config.severity, PatchSeverity.critical);
      expect(config.minPatch, 4);
    });

    test('parses recommended severity', () {
      final config = PatchConfig.fromRawJson(
        '{"severity":"recommended","min_patch":2}',
      );
      expect(config.severity, PatchSeverity.recommended);
      expect(config.minPatch, 2);
    });

    test('parses silent severity', () {
      final config = PatchConfig.fromRawJson(
        '{"severity":"silent","min_patch":0}',
      );
      expect(config.severity, PatchSeverity.silent);
      expect(config.minPatch, 0);
    });

    test('coerces double min_patch to int', () {
      final config = PatchConfig.fromRawJson(
        '{"severity":"critical","min_patch":5.0}',
      );
      expect(config.minPatch, 5);
    });

    test('falls back on malformed JSON', () {
      final config = PatchConfig.fromRawJson('{not valid');
      expect(config, PatchConfig.fallback);
    });

    test('falls back on empty string', () {
      expect(PatchConfig.fromRawJson(''), PatchConfig.fallback);
    });

    test('falls back on null', () {
      expect(PatchConfig.fromRawJson(null), PatchConfig.fallback);
    });

    test('unknown severity value falls back to silent', () {
      final config = PatchConfig.fromRawJson(
        '{"severity":"deadly","min_patch":1}',
      );
      expect(config.severity, PatchSeverity.silent);
    });

    test('missing keys use safe defaults', () {
      final config = PatchConfig.fromRawJson('{}');
      expect(config.severity, PatchSeverity.silent);
      expect(config.minPatch, 0);
    });

    test('non-numeric min_patch falls back to 0', () {
      final config = PatchConfig.fromRawJson(
        '{"severity":"critical","min_patch":"lots"}',
      );
      expect(config.minPatch, 0);
    });

    test('JSON that is not an object falls back', () {
      expect(PatchConfig.fromRawJson('[1,2,3]'), PatchConfig.fallback);
    });
  });
}
