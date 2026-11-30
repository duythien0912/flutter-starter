import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/core/config/environment_config.dart';
import 'package:app_starter/core/services/sentry_config.dart';

class AppCheckService {
  final Logger logger;
  bool _activated = false;

  AppCheckService({required this.logger});

  Future<void> initialize() async {
    final useDebugProvider = kDebugMode || EnvironmentManager.isDevelopment;
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: useDebugProvider
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
        providerApple: useDebugProvider
            ? const AppleDebugProvider()
            : const AppleAppAttestWithDeviceCheckFallbackProvider(),
      );
      _activated = true;
      logger.i('Firebase App Check activated');
    } catch (e, st) {
      logger.e('Firebase App Check activation failed', error: e);
      SentryConfig.captureException(e,
          stackTrace: st, hint: 'FirebaseAppCheck.activate');
    }
  }

  // Never throws: callers proceed without the token and the backend decides.
  Future<String?> getToken() async {
    if (!_activated) {
      logger.w('Firebase App Check not activated, skipping token');
      return null;
    }
    try {
      return await FirebaseAppCheck.instance.getToken();
    } catch (e, st) {
      logger.e('Firebase App Check token retrieval failed', error: e);
      SentryConfig.captureException(e,
          stackTrace: st, hint: 'FirebaseAppCheck.getToken');
      return null;
    }
  }
}
