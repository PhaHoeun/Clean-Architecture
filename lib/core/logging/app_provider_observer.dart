import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/app_failure.dart';

/// Lightweight Riverpod observer for logging and forwarding provider failures
/// to crash reporting (e.g., Crashlytics / Sentry).
final class AppProviderObserver extends ProviderObserver {
  const AppProviderObserver({required this.enabled, this.onError});

  final bool enabled;
  final void Function(Object error, StackTrace stackTrace)? onError;

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    final cause = error is UnknownFailure ? error.cause ?? error : error;
    onError?.call(cause, stackTrace);
    if (!enabled) return;
    final name = context.provider.name ?? context.provider.runtimeType;
    debugPrint('[Riverpod] $name failed: $cause');
  }
}
