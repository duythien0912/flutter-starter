import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:logger/logger.dart';
import 'package:app_starter/core/services/sentry_config.dart';

class AppTrackingService {
  final Logger logger;
  bool _requested = false;

  AppTrackingService({required this.logger});

  // Never throws: a failed consent request must not block the first screen.
  Future<void> requestIfNeeded() async {
    if (!Platform.isIOS || _requested) return;
    _requested = true;

    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status != TrackingStatus.notDetermined) {
        logger.i('ATT already answered: $status');
        return;
      }

      final result =
          await AppTrackingTransparency.requestTrackingAuthorization();
      logger.i('ATT prompt answered: $result');
    } catch (e, st) {
      logger.e('ATT request failed', error: e);
      SentryConfig.captureException(e,
          stackTrace: st, hint: 'AppTrackingTransparency.request');
    }
  }
}
