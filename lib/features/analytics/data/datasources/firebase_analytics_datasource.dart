import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../domain/constants/analytics_events.dart';
import 'analytics_datasource.dart';

class FirebaseAnalyticsDatasource implements AnalyticsDatasource {
  FirebaseAnalyticsDatasource({FirebaseAnalytics? analytics})
      : _injected = analytics;

  final FirebaseAnalytics? _injected;

  // Resolved per call: FirebaseAnalytics.instance throws when Firebase failed to initialize, so events are dropped then.
  FirebaseAnalytics? get _analytics =>
      _injected ?? (Firebase.apps.isEmpty ? null : FirebaseAnalytics.instance);

  static const int _maxParamCount = 25;
  static const int _maxStringLength = 100;

  @override
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? attributes,
  }) async {
    await _analytics?.logEvent(
      name: eventName,
      parameters: encode(attributes),
    );
  }

  // GA4 takes only String and num values: booleans become "true"/"false", nulls are dropped, limits applied.
  @visibleForTesting
  static Map<String, Object>? encode(Map<String, dynamic>? attributes) {
    if (attributes == null) return null;
    final result = <String, Object>{};
    for (final entry in attributes.entries) {
      if (result.length == _maxParamCount) {
        // GA4 keeps 25 params; the rest are dropped. Loud in debug only.
        if (kDebugMode &&
            attributes.entries
                .skip(_maxParamCount)
                .any((e) => e.value != null)) {
          debugPrint(
            'GA4 allows $_maxParamCount params per event; extra params dropped',
          );
        }
        break;
      }
      final value =
          entry.key == AnalyticsParams.errorMessage && entry.value is String
              ? _encodeValue(_scrubDigits(entry.value as String))
              : _encodeValue(entry.value);
      if (value != null) result[entry.key] = value;
    }
    return result.isEmpty ? null : result;
  }

  // error_message may echo a phone number or account id from the backend.
  static String _scrubDigits(String message) =>
      message.replaceAll(RegExp(r'\d{8,}'), '***');

  static Object? _encodeValue(Object? value) => switch (value) {
        null => null,
        bool() => value.toString(),
        num() => value,
        String() => value.length > _maxStringLength
            ? value.substring(0, _maxStringLength)
            : value,
        _ => _encodeValue(value.toString()),
      };
}
