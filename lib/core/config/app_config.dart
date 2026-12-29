import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppEnvironment {
  dev('DEV'),
  uat('UAT'),
  prod('PROD');

  const AppEnvironment(this.label);

  final String label;

  static AppEnvironment fromName(String value) {
    switch (value.toLowerCase()) {
      case 'prod':
      case 'production':
        return AppEnvironment.prod;
      case 'uat':
      case 'staging':
        return AppEnvironment.uat;
      case 'dev':
      case 'development':
      default:
        return AppEnvironment.dev;
    }
  }
}

/// Environment configuration injected via `--dart-define-from-file`
/// (e.g. `config/dev.json`, `config/uat.json`, `config/prod.json`).
@immutable
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appName,
    required this.appVersion,
    required this.baseUrl,
    required this.enableLogging,
  });

  factory AppConfig.fromEnvironment() {
    const envName = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    final environment = AppEnvironment.fromName(envName);
    const appName = String.fromEnvironment(
      'APP_NAME',
      defaultValue: 'Clean Shop (Dev)',
    );
    const rawVersion = String.fromEnvironment('APP_VERSION');
    final appVersion = rawVersion.isNotEmpty
        ? rawVersion
        : switch (environment) {
            AppEnvironment.dev => 'dev-v1.0.0',
            AppEnvironment.uat => 'uat-v1.0.0',
            AppEnvironment.prod => 'v1.0.0',
          };
    const baseUrl = String.fromEnvironment(
      'BASE_URL',
      defaultValue: 'https://dummyjson.com',
    );
    const enableLogging = bool.fromEnvironment(
      'ENABLE_LOGGING',
      defaultValue: kDebugMode,
    );

    return AppConfig(
      environment: environment,
      appName: appName,
      appVersion: appVersion,
      baseUrl: baseUrl,
      enableLogging: enableLogging,
    );
  }

  final AppEnvironment environment;
  final String appName;
  final String appVersion;
  final String baseUrl;
  final bool enableLogging;

  bool get isProduction => environment == AppEnvironment.prod;

  /// Whether the backend saves writes. DummyJSON only simulates them, so data
  /// changed by the user must be kept locally when running against it.
  bool get backendPersistsWrites => Uri.parse(baseUrl).host != 'dummyjson.com';
}

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});
