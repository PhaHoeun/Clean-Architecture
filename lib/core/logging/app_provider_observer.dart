import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lightweight Riverpod observer enabled in non-production environments.
final class AppProviderObserver extends ProviderObserver {
  const AppProviderObserver({required this.enabled});

  final bool enabled;

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    if (!enabled) return;
    final name = context.provider.name ?? context.provider.runtimeType;
    debugPrint('[Riverpod] $name failed: $error');
  }
}
