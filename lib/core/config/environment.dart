enum Environment {
  development,
  staging,
  production;

  static Environment fromString(String env) {
    switch (env.toLowerCase()) {
      case 'dev':
      case 'development':
        return Environment.development;
      case 'uat':
      case 'staging':
      case 'stg':
        return Environment.staging;
      case 'prod':
      case 'production':
        return Environment.production;
      default:
        return Environment.development;
    }
  }

  String get displayName {
    switch (this) {
      case Environment.development:
        return 'Development';
      case Environment.staging:
        return 'UAT';
      case Environment.production:
        return 'Production';
    }
  }

  String get shortName {
    switch (this) {
      case Environment.development:
        return 'DEV';
      case Environment.staging:
        return 'UAT';
      case Environment.production:
        return 'PROD';
    }
  }

  bool get isProduction => this == Environment.production;

  bool get isDevelopment => this == Environment.development;

  bool get isStaging => this == Environment.staging;
}
