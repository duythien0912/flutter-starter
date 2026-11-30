import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import '../config/environment_config.dart';
import 'sentry_identifier_service.dart';

class SentryConfig {
  SentryConfig._();

  static const String _sentryDsn = String.fromEnvironment(
    'SENTRY_DSN',
    defaultValue: '',
  );

  static bool get isEnabled => _sentryDsn.isNotEmpty;

  static String get dsn => _sentryDsn;

  static Future<void> initialize(AppRunner appRunner) async {
    if (!isEnabled) {
      appRunner();
      return;
    }

    await SentryFlutter.init(
      (options) async {
        options.dsn = dsn;

        options.environment =
            EnvironmentManager.currentEnvironment.shortName.toLowerCase();

        final packageInfo = await PackageInfo.fromPlatform();
        options.release =
            '${packageInfo.packageName}@${packageInfo.version}+${packageInfo.buildNumber}';

        options.tracesSampleRate = EnvironmentManager.isProduction ? 0.2 : 1.0;
        // ignore: experimental_member_use
        options.profilesSampleRate =
            EnvironmentManager.isProduction ? 0.2 : 1.0;

        options.enableAutoPerformanceTracing = true;
        options.enableAutoSessionTracking = true;

        options.debug = kDebugMode;

        options.attachScreenshot = true;
        options.screenshotQuality = SentryScreenshotQuality.medium;
        // Screenshots leave the device: mask text and images (phone, OTP, names).
        options.privacy.maskAllImages = true;
        options.privacy.maskAllText = true;

        // ignore: experimental_member_use
        options.attachViewHierarchy = true;

        options.sendDefaultPii = false;

        options.beforeSend = (event, hint) {
          // Dio errors are reported manually with fingerprints; drop the zone handler's copy.
          final isDioException = event.exceptions?.any(
                (e) => e.type == 'DioException',
              ) ??
              false;
          if (isDioException) {
            final isManual = event.tags?['manual_capture'] == 'true';
            if (!isManual) {
              return null;
            }
          }

          event.request
            ?..queryString = '[REDACTED]'
            ..cookies = '[REDACTED]';
          event.user?.ipAddress = null;
          event.user?.username = null;

          return event;
        };

        options.beforeBreadcrumb = (breadcrumb, hint) {
          if (breadcrumb == null) return null;

          final data = breadcrumb.data;
          if (data != null) {
            final uri = Uri.tryParse('${data['url']}');
            if (uri != null && uri.hasQuery) {
              data['url'] = '${uri.scheme}://${uri.host}${uri.path}';
            }
            data.remove('username');
          }

          return breadcrumb;
        };
      },
      appRunner: appRunner,
    );
  }

  static Future<void> captureException(
    dynamic exception, {
    dynamic stackTrace,
    String? hint,
    ScopeCallback? withScope,
  }) async {
    if (!isEnabled) return;

    await Sentry.captureException(
      exception,
      stackTrace: stackTrace,
      hint: hint != null ? Hint.withMap({'hint': hint}) : null,
      withScope: withScope,
    );
  }

  static Future<void> captureMessage(
    String message, {
    SentryLevel level = SentryLevel.info,
    String? hint,
  }) async {
    if (!isEnabled) return;

    await Sentry.captureMessage(
      message,
      level: level,
      hint: hint != null ? Hint.withMap({'hint': hint}) : null,
    );
  }

  static void addBreadcrumb(
    String message, {
    String? category,
    SentryLevel level = SentryLevel.info,
    Map<String, dynamic>? data,
  }) {
    if (!isEnabled) return;

    Sentry.addBreadcrumb(
      Breadcrumb(
        message: message,
        category: category,
        level: level,
        data: data,
      ),
    );
  }

  // The user id is pseudonymized through SentryIdentifierService.
  static Future<void> setUser({
    required String userId,
    Future<String?> Function(String userId)? fetchFromBackend,
  }) async {
    if (!isEnabled) return;

    final sentryIdentifier = await SentryIdentifierService.instance
        .getSentryIdentifier(userId, fetchFromBackend: fetchFromBackend);

    await Sentry.configureScope((scope) {
      scope.setUser(
        SentryUser(
          id: sentryIdentifier,
          ipAddress: null,
        ),
      );
    });
  }

  static Future<void> clearUser() async {
    if (!isEnabled) return;

    await Sentry.configureScope((scope) {
      scope.setUser(null);
    });
  }

  static Future<void> setContext({
    required String key,
    required Map<String, dynamic> value,
  }) async {
    if (!isEnabled) return;

    await Sentry.configureScope((scope) {
      scope.setContexts(key, value);
    });
  }

  static Future<void> setTag({
    required String key,
    required String value,
  }) async {
    if (!isEnabled) return;

    await Sentry.configureScope((scope) {
      scope.setTag(key, value);
    });
  }

  static Future<void> close() async {
    if (!isEnabled) return;
    await Sentry.close();
  }
}

typedef AppRunner = void Function();
