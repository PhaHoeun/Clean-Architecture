import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

import 'core/config/app_config.dart';

/// Flavor-aware [FirebaseOptions] for `clean-architecture-pha`.
class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  static FirebaseOptions forEnvironment(AppEnvironment environment) {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return switch (environment) {
          AppEnvironment.dev => androidDev,
          AppEnvironment.uat => androidUat,
          AppEnvironment.prod => androidProd,
        };
      case TargetPlatform.iOS:
        return switch (environment) {
          AppEnvironment.dev => iosDev,
          AppEnvironment.uat => iosUat,
          AppEnvironment.prod => iosProd,
        };
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for $defaultTargetPlatform.',
        );
    }
  }

  static const FirebaseOptions androidProd = FirebaseOptions(
    apiKey: 'AIzaSyCzLn_C7be0Ne4FiHuOvgE7TAP0cRktazA',
    appId: '1:97979440066:android:79859d2b4d6ecd62c4545b',
    messagingSenderId: '97979440066',
    projectId: 'clean-architecture-pha',
    storageBucket: 'clean-architecture-pha.firebasestorage.app',
  );

  static const FirebaseOptions androidUat = FirebaseOptions(
    apiKey: 'AIzaSyCzLn_C7be0Ne4FiHuOvgE7TAP0cRktazA',
    appId: '1:97979440066:android:d82208da10381573c4545b',
    messagingSenderId: '97979440066',
    projectId: 'clean-architecture-pha',
    storageBucket: 'clean-architecture-pha.firebasestorage.app',
  );

  static const FirebaseOptions androidDev = FirebaseOptions(
    apiKey: 'AIzaSyCzLn_C7be0Ne4FiHuOvgE7TAP0cRktazA',
    appId: '1:97979440066:android:a7aa1abd711952d2c4545b',
    messagingSenderId: '97979440066',
    projectId: 'clean-architecture-pha',
    storageBucket: 'clean-architecture-pha.firebasestorage.app',
  );

  static const FirebaseOptions iosProd = FirebaseOptions(
    apiKey: 'AIzaSyBHJrePHgKs7JQEP214XlJjk0C1YtA1WRA',
    appId: '1:97979440066:ios:2ccdf2b572eb55e2c4545b',
    messagingSenderId: '97979440066',
    projectId: 'clean-architecture-pha',
    storageBucket: 'clean-architecture-pha.firebasestorage.app',
    iosBundleId: 'pha.structure.cleanArchitecture',
  );

  static const FirebaseOptions iosUat = FirebaseOptions(
    apiKey: 'AIzaSyBHJrePHgKs7JQEP214XlJjk0C1YtA1WRA',
    appId: '1:97979440066:ios:d5e7090adc403da1c4545b',
    messagingSenderId: '97979440066',
    projectId: 'clean-architecture-pha',
    storageBucket: 'clean-architecture-pha.firebasestorage.app',
    iosBundleId: 'pha.structure.cleanArchitecture.uat',
  );

  static const FirebaseOptions iosDev = FirebaseOptions(
    apiKey: 'AIzaSyBHJrePHgKs7JQEP214XlJjk0C1YtA1WRA',
    appId: '1:97979440066:ios:e6781bd3c23ebccfc4545b',
    messagingSenderId: '97979440066',
    projectId: 'clean-architecture-pha',
    storageBucket: 'clean-architecture-pha.firebasestorage.app',
    iosBundleId: 'pha.structure.cleanArchitecture.dev',
  );
}
