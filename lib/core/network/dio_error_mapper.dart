import 'package:dio/dio.dart';

import '../error/app_failure.dart';

/// Converts low-level [DioException]s into domain-friendly [AppFailure]s.
AppFailure mapDioError(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.connectionError:
      return const NetworkFailure();

    case DioExceptionType.cancel:
      return const UnknownFailure('Request was cancelled.');

    case DioExceptionType.badResponse:
      final statusCode = error.response?.statusCode;
      final serverMessage = _extractServerMessage(error.response?.data);

      if (statusCode == 401 || statusCode == 403) {
        return AuthFailure(
          serverMessage ?? 'Invalid credentials or expired session.',
        );
      }
      if (statusCode == 400 || statusCode == 422) {
        return ValidationFailure(
          serverMessage ?? 'Please check your input and try again.',
        );
      }
      return ServerFailure(
        serverMessage ?? 'Server error (${statusCode ?? 'unknown'}).',
        statusCode: statusCode,
      );

    case DioExceptionType.badCertificate:
    case DioExceptionType.unknown:
      return UnknownFailure.from(error.error ?? error);
  }
}

/// Runs an API call so that it only ever throws [AppFailure]s, including when
/// the response body does not have the expected shape.
Future<T> guardApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on AppFailure {
    rethrow;
  } on DioException catch (error, stackTrace) {
    Error.throwWithStackTrace(mapDioError(error), stackTrace);
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(UnknownFailure.from(error), stackTrace);
  }
}

String? _extractServerMessage(Object? data) {
  if (data is Map<String, dynamic>) {
    final message = data['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message;
    }
  }
  return null;
}
