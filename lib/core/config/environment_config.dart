import 'package:flutter/foundation.dart';
import 'environment.dart';

class EnvironmentConfig {
  final Environment environment;
  final String apiBaseUrl;
  final String appName;
  final bool enableLogging;
  final bool enableCrashReporting;
  final bool enableAnalytics;
  final bool showDebugBanner;
  final Duration apiTimeout;
  final Duration cacheTimeout;
  final List<String> sslCertificateHashes;
  final String landingPageUrl;
  final bool useMockApi;

  const EnvironmentConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.appName,
    this.enableLogging = true,
    this.enableCrashReporting = false,
    this.enableAnalytics = false,
    this.showDebugBanner = false,
    this.apiTimeout = const Duration(seconds: 30),
    this.cacheTimeout = const Duration(days: 7),
    this.sslCertificateHashes = const [],
    this.landingPageUrl = '',
    this.useMockApi = false,
  });

  static const development = EnvironmentConfig(
    environment: Environment.development,
    apiBaseUrl: '',
    appName: '',
    enableCrashReporting: false,
    enableAnalytics: false,
    apiTimeout: Duration(seconds: 60),
    cacheTimeout: Duration(minutes: 5),
    sslCertificateHashes: [],
    landingPageUrl: 'https://example.com',
  );

  static const staging = EnvironmentConfig(
    environment: Environment.staging,
    apiBaseUrl: '',
    appName: '',
    enableCrashReporting: true,
    enableAnalytics: false,
    apiTimeout: Duration(seconds: 30),
    cacheTimeout: Duration(hours: 1),
    sslCertificateHashes: [],
    landingPageUrl: 'https://example.com',
  );

  static const production = EnvironmentConfig(
    environment: Environment.production,
    apiBaseUrl: '',
    appName: '',
    enableCrashReporting: true,
    enableAnalytics: true,
    apiTimeout: Duration(seconds: 30),
    cacheTimeout: Duration(days: 7),
    sslCertificateHashes: [],
    landingPageUrl: 'https://example.com',
  );

  static EnvironmentConfig forEnvironment(Environment env) {
    switch (env) {
      case Environment.development:
        return development;
      case Environment.staging:
        return staging;
      case Environment.production:
        return production;
    }
  }

  EnvironmentConfig copyWith({
    Environment? environment,
    String? apiBaseUrl,
    String? appName,
    bool? enableLogging,
    bool? enableCrashReporting,
    bool? enableAnalytics,
    bool? showDebugBanner,
    Duration? apiTimeout,
    Duration? cacheTimeout,
    List<String>? sslCertificateHashes,
    String? landingPageUrl,
    bool? useMockApi,
  }) {
    return EnvironmentConfig(
      environment: environment ?? this.environment,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      appName: appName ?? this.appName,
      enableLogging: enableLogging ?? this.enableLogging,
      enableCrashReporting: enableCrashReporting ?? this.enableCrashReporting,
      enableAnalytics: enableAnalytics ?? this.enableAnalytics,
      showDebugBanner: showDebugBanner ?? this.showDebugBanner,
      apiTimeout: apiTimeout ?? this.apiTimeout,
      cacheTimeout: cacheTimeout ?? this.cacheTimeout,
      sslCertificateHashes: sslCertificateHashes ?? this.sslCertificateHashes,
      landingPageUrl: landingPageUrl ?? this.landingPageUrl,
      useMockApi: useMockApi ?? this.useMockApi,
    );
  }

  @override
  String toString() {
    return 'EnvironmentConfig(${environment.displayName}, $apiBaseUrl)';
  }
}

class EnvironmentManager {
  static EnvironmentConfig? _currentConfig;

  static EnvironmentConfig get config {
    if (_currentConfig == null) {
      throw StateError(
        'EnvironmentManager not initialized. Call EnvironmentManager.initialize() first.',
      );
    }
    return _currentConfig!;
  }

  static bool get isInitialized => _currentConfig != null;

  static void initialize([String? envString]) {
    final env = envString != null
        ? Environment.fromString(envString)
        : (kDebugMode ? Environment.development : Environment.production);

    var baseConfig = EnvironmentConfig.forEnvironment(env);

    _currentConfig = baseConfig.copyWith(
      appName: _getEnvString('APP_NAME'),
      apiBaseUrl: _getEnvString('API_BASE_URL'),
      showDebugBanner: _getEnvBool('SHOW_DEBUG_BANNER'),
      enableLogging: _getEnvBool('ENABLE_LOGGING'),
      landingPageUrl: _getEnvString('LANDING_PAGE_URL'),
      useMockApi: _getEnvBool('USE_MOCK_API'),
      sslCertificateHashes: _getEnvList('SSL_CERTIFICATE_HASHES'),
    );

    if (kDebugMode) {
      print(
          '🌍 Environment initialized: ${_currentConfig!.environment.displayName}');
      print('📱 App Name: ${_currentConfig!.appName}');
      print('📡 API Base URL: ${_currentConfig!.apiBaseUrl}');
      print(
          '🔒 SSL Pinning: ${_currentConfig!.sslCertificateHashes.isNotEmpty}');
    }

    _validate(_currentConfig!);
  }

  static void _validate(EnvironmentConfig cfg) {
    final missing = <String>[];

    if (cfg.apiBaseUrl.isEmpty) missing.add('API_BASE_URL');
    if (cfg.appName.isEmpty) missing.add('APP_NAME');

    if (cfg.environment.isProduction && cfg.useMockApi) {
      throw StateError(
        'EnvironmentManager: USE_MOCK_API=true is not allowed in production.',
      );
    }

    if (missing.isNotEmpty) {
      throw StateError(
        'EnvironmentManager: missing required --dart-define values: '
        '${missing.join(', ')}. '
        'The app cannot start without these fields.',
      );
    }
  }

  static String? _getEnvString(String key) {
    switch (key) {
      case 'APP_NAME':
        const value = String.fromEnvironment('APP_NAME', defaultValue: '');
        return value.isEmpty ? null : value;
      case 'API_BASE_URL':
        const value = String.fromEnvironment('API_BASE_URL', defaultValue: '');
        return value.isEmpty ? null : value;
      case 'LANDING_PAGE_URL':
        const ladigValue =
            String.fromEnvironment('LANDING_PAGE_URL', defaultValue: '');
        return ladigValue.isEmpty ? null : ladigValue;
      default:
        return null;
    }
  }

  static bool? _getEnvBool(String key) {
    switch (key) {
      case 'SHOW_DEBUG_BANNER':
        const value =
            String.fromEnvironment('SHOW_DEBUG_BANNER', defaultValue: '');
        if (value.isEmpty) return null;
        return value.toLowerCase() == 'true';
      case 'ENABLE_LOGGING':
        const value =
            String.fromEnvironment('ENABLE_LOGGING', defaultValue: '');
        if (value.isEmpty) return null;
        return value.toLowerCase() == 'true';
      case 'USE_MOCK_API':
        const value = String.fromEnvironment('USE_MOCK_API', defaultValue: '');
        if (value.isEmpty) return null;
        return value.toLowerCase() == 'true';
      default:
        return null;
    }
  }

  static List<String>? _getEnvList(String key) {
    switch (key) {
      case 'SSL_CERTIFICATE_HASHES':
        const sslValue =
            String.fromEnvironment('SSL_CERTIFICATE_HASHES', defaultValue: '');
        if (sslValue.isEmpty) return null;
        return sslValue
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      default:
        return null;
    }
  }

  static Environment get currentEnvironment => config.environment;

  static bool get isProduction => config.environment.isProduction;

  static bool get isDevelopment => config.environment.isDevelopment;

  static bool get isStaging => config.environment.isStaging;
}
