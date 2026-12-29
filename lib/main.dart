import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/error/retry_policy.dart';
import 'core/logging/app_provider_observer.dart';
import 'core/logging/crash_reporter.dart';
import 'core/storage/local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final config = AppConfig.fromEnvironment();
  final crashReporter = CrashReporter(config: config);
  await crashReporter.initialize();

  _setupGlobalErrorHandling(crashReporter);

  runApp(
    ProviderScope(
      retry: retryTransientFailures,
      observers: [
        AppProviderObserver(
          enabled: config.enableLogging,
          onError: (error, stackTrace) {
            crashReporter.recordError('Riverpod', error, stackTrace);
          },
        ),
      ],
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appConfigProvider.overrideWithValue(config),
        crashReporterProvider.overrideWithValue(crashReporter),
      ],
      child: const CleanShopApp(),
    ),
  );
}

void _setupGlobalErrorHandling(CrashReporter crashReporter) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    crashReporter.recordFlutterFatalError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    crashReporter.recordError('PlatformDispatcher', error, stack, fatal: true);
    return true;
  };
}
