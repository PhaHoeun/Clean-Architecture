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

  Completer<String?>? _refreshCompleter;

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

    final newToken = await _refreshAccessToken();
    if (newToken == null) {
      await _secureStorage.clearTokens();
      _onSessionExpired();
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

  Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final refreshToken = await _secureStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final response = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken, 'expiresInMins': 30},
      );

      final data = response.data;
      final accessToken = data?['accessToken'] as String?;
      final nextRefreshToken = data?['refreshToken'] as String? ?? refreshToken;

      if (accessToken != null && accessToken.isNotEmpty) {
        await _secureStorage.saveTokens(
          accessToken: accessToken,
          refreshToken: nextRefreshToken,
        );
        completer.complete(accessToken);
        return accessToken;
      }

      completer.complete(null);
      return null;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }
}
