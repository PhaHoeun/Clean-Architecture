import 'package:clean_architecture/core/config/app_config.dart';
import 'package:clean_architecture/core/logging/crash_reporter.dart';
import 'package:clean_architecture/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DefaultFirebaseOptions', () {
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
    });

    test('returns distinct Android app IDs per environment', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      final dev = DefaultFirebaseOptions.forEnvironment(AppEnvironment.dev);
      final uat = DefaultFirebaseOptions.forEnvironment(AppEnvironment.uat);
      final prod = DefaultFirebaseOptions.forEnvironment(AppEnvironment.prod);

      expect(dev.projectId, 'clean-architecture-pha');
      expect(uat.projectId, 'clean-architecture-pha');
      expect(prod.projectId, 'clean-architecture-pha');
      expect({dev.appId, uat.appId, prod.appId}, hasLength(3));
      expect(prod.appId, '1:97979440066:android:79859d2b4d6ecd62c4545b');
    });

    test('returns distinct iOS app IDs and bundle IDs per environment', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      final dev = DefaultFirebaseOptions.forEnvironment(AppEnvironment.dev);
      final uat = DefaultFirebaseOptions.forEnvironment(AppEnvironment.uat);
      final prod = DefaultFirebaseOptions.forEnvironment(AppEnvironment.prod);

      expect(dev.iosBundleId, 'pha.structure.cleanArchitecture.dev');
      expect(uat.iosBundleId, 'pha.structure.cleanArchitecture.uat');
      expect(prod.iosBundleId, 'pha.structure.cleanArchitecture');
      expect({dev.appId, uat.appId, prod.appId}, hasLength(3));
    });

    test('throws UnsupportedError on unsupported desktop platforms', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;

      expect(
        () => DefaultFirebaseOptions.forEnvironment(AppEnvironment.prod),
        throwsUnsupportedError,
      );
    });
  });

  group('CrashReporter', () {
    test(
      'does not invoke Firebase on unsupported test host platform',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        const config = AppConfig(
          environment: AppEnvironment.prod,
          appName: 'Clean Shop',
          appVersion: 'v1.0.0',
          baseUrl: 'https://dummyjson.com',
          enableLogging: false,
        );
        final reporter = CrashReporter(config: config);

        await reporter.initialize();
        reporter.recordError('test', StateError('boom'), StackTrace.empty);
        reporter.recordFlutterFatalError(
          FlutterErrorDetails(exception: StateError('flutter boom')),
        );
        await reporter.setUserIdentifier('user-1');
        await reporter.log('breadcrumb');

        debugDefaultTargetPlatformOverride = null;
      },
    );
  });
}
