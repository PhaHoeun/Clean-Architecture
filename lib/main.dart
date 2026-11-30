import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/logging/app_provider_observer.dart';
import 'core/storage/local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final config = AppConfig.fromEnvironment();

  _setupGlobalErrorHandling(config);

  runApp(
    ProviderScope(
      observers: [
        AppProviderObserver(
          enabled: config.enableLogging,
          onError: (error, stackTrace) {
            _reportError('Riverpod', error, stackTrace, config);
          },
        ),
      ],
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appConfigProvider.overrideWithValue(config),
      ],
      child: const CleanShopApp(),
    ),
  );
}

void _setupGlobalErrorHandling(AppConfig config) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _reportError(
      'FlutterError',
      details.exception,
      details.stack ?? StackTrace.current,
      config,
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    _reportError('PlatformDispatcher', error, stack, config);
    return true;
  };
}

void _reportError(
  String source,
  Object error,
  StackTrace stackTrace,
  AppConfig config,
) {
  // Hook Crashlytics / Sentry reporting here when integrated.
  if (config.enableLogging) {
    debugPrint('[$source] $error\n$stackTrace');
  }
}
