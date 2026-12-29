/// Base failure type returned across domain and presentation layers.
///
/// Using a `sealed class` lets UI and controllers exhaustively handle
/// specific failure categories without leaking Dio or JSON exceptions.
sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  /// Whether the same request may succeed later without any change
  /// (offline, timeout, or server-side error).
  bool get isTransient => switch (this) {
    NetworkFailure() => true,
    ServerFailure(:final statusCode) => statusCode != null && statusCode >= 500,
    AuthFailure() || ValidationFailure() || UnknownFailure() => false,
  };

  @override
  String toString() => message;
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure([
    super.message = 'No internet connection. Please check your network.',
  ]);
}

final class AuthFailure extends AppFailure {
  const AuthFailure([super.message = 'Session expired. Please sign in again.'])
    : super(statusCode: 401);
}

final class ServerFailure extends AppFailure {
  const ServerFailure(super.message, {super.statusCode});
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message) : super(statusCode: 400);
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure([
    super.message = 'Something went wrong. Please try again.',
  ]) : cause = null;

  /// Wraps an unexpected error, keeping it as [cause] for crash reports.
  const UnknownFailure.from(Object this.cause)
    : super('Something went wrong. Please try again.');

  final Object? cause;
}

/// Text that is safe to show to users for any [error].
String failureMessage(Object? error) =>
    error is AppFailure ? error.message : const UnknownFailure().message;
