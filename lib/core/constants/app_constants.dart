import 'package:package_info_plus/package_info_plus.dart';
import '../config/environment_config.dart';

class AppConstants {
  AppConstants._();

  static String get baseUrl => EnvironmentManager.config.apiBaseUrl;
  static const String apiVersion = 'v1';

  static String? _appVersion;
  static String? _buildNumber;
  static String? _fullVersion;

  static Future<void> initialize() async {
    final packageInfo = await PackageInfo.fromPlatform();
    _appVersion = packageInfo.version;
    _buildNumber = packageInfo.buildNumber;
    _fullVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
  }

  static String? get appVersion {
    return _appVersion;
  }

  static String? get buildNumber {
    return _buildNumber;
  }

  static String? get fullVersion {
    return _fullVersion;
  }

  static String get appName => EnvironmentManager.config.appName;

  static const String authTokenKey = 'auth_token';
  static const String userIdKey = 'user_id';

  static const String databaseName = 'app_starter.db';
  static const int databaseVersion = 1;

  static Duration get connectTimeout => EnvironmentManager.config.apiTimeout;
  static Duration get receiveTimeout => EnvironmentManager.config.apiTimeout;
  static Duration get sendTimeout => EnvironmentManager.config.apiTimeout;

  static const int defaultPageSize = 20;

  static Duration get cacheValidDuration =>
      EnvironmentManager.config.cacheTimeout;

  static bool get enableLogging => EnvironmentManager.config.enableLogging;
  static bool get enableCrashReporting =>
      EnvironmentManager.config.enableCrashReporting;
  static bool get enableAnalytics => EnvironmentManager.config.enableAnalytics;
}
