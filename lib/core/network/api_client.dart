import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';

/// Broadcasts an event whenever token refresh fails and the user must sign in again.
final sessionExpiredControllerProvider = Provider<StreamController<void>>((
  ref,
) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  final sessionExpiredController = ref.watch(sessionExpiredControllerProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  // Separate Dio instance for refreshing tokens without re-entering AuthInterceptor.
  final refreshDio = Dio(
    BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.add(
    _AuthInterceptor(
      dio: dio,
      refreshDio: refreshDio,
      secureStorage: secureStorage,
      onSessionExpired: () => sessionExpiredController.add(null),
    ),
  );

  if (config.enableLogging) {
    dio.interceptors.add(
      LogInterceptor(requestBody: false, responseBody: false),
    );
  }

  ref.onDispose(() {
    dio.close();
    refreshDio.close();
  });

  return dio;
});

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor({
    required this._dio,
    required this._refreshDio,
    required this._secureStorage,
    required this._onSessionExpired,
  });

  final Dio _dio;
  final Dio _refreshDio;
  final SecureStorage _secureStorage;
  final void Function() _onSessionExpired;

  /// Refresh currently in flight, shared by every request that hits a 401.
  Future<String?>? _refreshInFlight;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _secureStorage.getAccessToken();
    if (token != null &&
        token.isNotEmpty &&
        !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final isAuthEndpoint =
        path.contains('/auth/login') || path.contains('/auth/refresh');
    final alreadyRetried = err.requestOptions.extra['_retried'] == true;

    if (statusCode != 401 || isAuthEndpoint || alreadyRetried) {
      handler.next(err);
      return;
    }

    final String? newToken;
    try {
      newToken = await _refreshAccessToken(
        rejectedAuthorization: err.requestOptions.headers['Authorization'],
      );
    } on DioException catch (refreshError) {
      // Surface the refresh error rather than the original 401: callers treat
      // a 401 as an expired session and would clear still-valid tokens.
      handler.next(refreshError);
      return;
    } catch (error, stackTrace) {
      handler.next(
        DioException(
          requestOptions: err.requestOptions,
          error: error,
          stackTrace: stackTrace,
        ),
      );
      return;
    }

    if (newToken == null) {
      handler.next(err);
      return;
    }

    try {
      final options = err.requestOptions;
      options.headers['Authorization'] = 'Bearer $newToken';
      options.extra['_retried'] = true;
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// Returns a usable access token, or `null` when the session has expired.
  ///
  /// Throws when the refresh could not be completed (offline, timeout, 5xx);
  /// tokens are kept in that case so a later request can try again.
  Future<String?> _refreshAccessToken({
    required Object? rejectedAuthorization,
  }) {
    // Assigned synchronously so parallel 401s cannot each start a refresh.
    return _refreshInFlight ??= _performRefresh(rejectedAuthorization)
        .whenComplete(() => _refreshInFlight = null);
  }

  Future<String?> _performRefresh(Object? rejectedAuthorization) async {
    // A slow 401 may arrive after another request already refreshed the token.
    final storedToken = await _secureStorage.getAccessToken();
    if (storedToken != null &&
        storedToken.isNotEmpty &&
        rejectedAuthorization != 'Bearer $storedToken') {
      return storedToken;
    }

    final refreshToken = await _secureStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return _expireSession();
    }

    final Response<Map<String, dynamic>> response;
    try {
      response = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken, 'expiresInMins': 30},
      );
    } on DioException catch (error) {
      final isRejected = const {
        400,
        401,
        403,
      }.contains(error.response?.statusCode);
      if (isRejected) return _expireSession();
      rethrow;
    }

    final accessToken = response.data?['accessToken'] as String?;
    if (accessToken == null || accessToken.isEmpty) {
      throw const FormatException('Refresh response has no access token.');
    }

    await _secureStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: response.data?['refreshToken'] as String? ?? refreshToken,
    );
    return accessToken;
  }

  Future<String?> _expireSession() async {
    await _secureStorage.clearTokens();
    _onSessionExpired();
    return null;
  }
}
