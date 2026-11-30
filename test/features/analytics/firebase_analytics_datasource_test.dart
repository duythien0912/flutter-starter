import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/features/analytics/data/datasources/firebase_analytics_datasource.dart';

void main() {
  group('FirebaseAnalyticsDatasource.encode', () {
    test('booleans become "true"/"false" strings', () {
      expect(
        FirebaseAnalyticsDatasource.encode({'a': true, 'b': false}),
        {'a': 'true', 'b': 'false'},
      );
    });

    test('null values are dropped, an all-null map becomes null', () {
      expect(FirebaseAnalyticsDatasource.encode({'a': null, 'b': 1}), {'b': 1});
      expect(FirebaseAnalyticsDatasource.encode({'a': null}), isNull);
      expect(FirebaseAnalyticsDatasource.encode(null), isNull);
    });

    test('strings are cut to 100 chars, numbers pass through', () {
      final out = FirebaseAnalyticsDatasource.encode({
        's': 'x' * 150,
        'i': 3,
        'd': 1.5,
      })!;
      expect((out['s'] as String).length, 100);
      expect(out['i'], 3);
      expect(out['d'], 1.5);
    });

    test('other objects are sent as their string form', () {
      expect(FirebaseAnalyticsDatasource.encode({'u': Uri.parse('app://home')}),
          {'u': 'app://home'});
    });

    test('at most 25 params are kept', () {
      final out = FirebaseAnalyticsDatasource.encode(
        {for (var i = 0; i < 30; i++) 'p$i': i},
      )!;
      expect(out.length, 25);
    });

    test('error_message has digit runs of 8+ masked, other keys untouched', () {
      final out = FirebaseAnalyticsDatasource.encode({
        'error_message': 'Phone 0912345678 not found, code 1234567',
        'other': 'call 0912345678',
      })!;
      expect(out['error_message'], 'Phone *** not found, code 1234567');
      expect(out['other'], 'call 0912345678');
    });
  });

  test('builds and drops events when Firebase never initialized', () async {
    // No Firebase.initializeApp() in tests: FirebaseAnalytics.instance throws.
    final datasource = FirebaseAnalyticsDatasource();
    await expectLater(
      datasource.trackEvent('screen_view', attributes: {'a': 1}),
      completes,
    );
  });
}
