import 'package:app_starter/core/config/environment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Given an environment name from the dart-define ENV,', () {
    test('when it is uat, then it maps to the staging environment.', () {
      expect(Environment.fromString('uat'), Environment.staging);
    });

    test('when it is prod, then it maps to the production environment.', () {
      expect(Environment.fromString('prod'), Environment.production);
    });
  });
}
