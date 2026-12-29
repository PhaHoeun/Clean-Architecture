import 'app_failure.dart';

const _maxRetries = 2;

/// Riverpod retry rule: retries only failures that may resolve on their own.
///
/// Riverpod's default retries every exception up to 10 times, which leaves
/// permanent errors such as a 404 behind a long loading spinner.
Duration? retryTransientFailures(int retryCount, Object error) {
  if (error is! AppFailure || !error.isTransient) return null;
  if (retryCount >= _maxRetries) return null;
  return Duration(milliseconds: 500 * (1 << retryCount));
}
