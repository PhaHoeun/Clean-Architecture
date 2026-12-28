import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../firebase_options.dart';
import '../config/app_config.dart';

/// Wraps Firebase Crashlytics initialization and error reporting with safe
/// fallbacks for debug builds and unsupported platforms.
final class CrashReporter {
  CrashReporter({required this.config, bool? enabled})
    : _crashlyticsEnabled = enabled ?? false;

  final AppConfig config;
  bool _crashlyticsEnabled;

  static bool get isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  /// Initializes Firebase and configures Crashlytics collection.
  ///
  /// Crashlytics uploads are enabled only in non-debug builds so local
  /// development errors do not pollute live crash dashboards.
  Future<void> initialize() async {
    if (!isSupportedPlatform) return;

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.forEnvironment(config.environment),
    );

    final crashlytics = FirebaseCrashlytics.instance;
    final collectCrashes = !kDebugMode;
    await crashlytics.setCrashlyticsCollectionEnabled(collectCrashes);
    await crashlytics.setCustomKey('environment', config.environment.name);
    await crashlytics.setCustomKey('app_version', config.appVersion);
    _crashlyticsEnabled = collectCrashes;
  }

  void recordFlutterFatalError(FlutterErrorDetails details) {
    if (config.enableLogging) {
      debugPrint('[FlutterError] ${details.exception}\n${details.stack}');
    }
    if (!_crashlyticsEnabled) return;
    unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(details));
  }

  void recordError(
    String source,
    Object error,
    StackTrace stackTrace, {
    bool fatal = false,
  }) {
    if (config.enableLogging) {
      debugPrint('[$source] $error\n$stackTrace');
    }
    if (!_crashlyticsEnabled) return;
    unawaited(
      FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        reason: source,
        fatal: fatal,
      ),
    );
  }

  Future<void> setUserIdentifier(String identifier) async {
    if (!isSupportedPlatform) return;
    await FirebaseCrashlytics.instance.setUserIdentifier(identifier);
  }

  Future<void> log(String message) async {
    if (config.enableLogging) {
      debugPrint('[CrashLog] $message');
    }
    if (!_crashlyticsEnabled) return;
    await FirebaseCrashlytics.instance.log(message);
  }
}

final crashReporterProvider = Provider<CrashReporter>((ref) {
  return CrashReporter(config: ref.watch(appConfigProvider));
});
