import 'dart:convert';
import 'dart:io';

import 'package:clean_architecture/core/config/app_config.dart';
import 'package:clean_architecture/core/error/app_failure.dart';
import 'package:clean_architecture/core/network/api_client.dart';
import 'package:clean_architecture/core/storage/secure_storage.dart';
import 'package:clean_architecture/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSecureStorage implements SecureStorage {
  String? accessToken = 'old';
  String? refreshToken = 'refresh_1';

  @override
  Future<String?> getAccessToken() async {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    return accessToken;
  }

  @override
  Future<String?> getRefreshToken() async {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    return refreshToken;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
  }
}

void main() {
  late HttpServer server;
  late _FakeSecureStorage storage;
  late ProviderContainer container;
  late Dio dio;
  late int refreshCalls;
  late int expiredEvents;
  late int refreshStatus;
  late Map<String, Object?> refreshBody;

  /// Number of 401s the server holds back so they are all sent together.
  late int unauthorizedBatchSize;

  Future<void> respond(HttpRequest request, int status, Object body) {
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    return request.response.close();
  }

  setUp(() async {
    refreshCalls = 0;
    expiredEvents = 0;
    refreshStatus = 200;
    refreshBody = {'accessToken': 'new', 'refreshToken': 'refresh_2'};
    unauthorizedBatchSize = 1;
    final heldRequests = <HttpRequest>[];

    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (request.uri.path == '/auth/refresh') {
        refreshCalls++;
        await request.drain<void>();
        await respond(request, refreshStatus, refreshBody);
        return;
      }
      if (request.headers.value('authorization') == 'Bearer new') {
        await respond(request, 200, {'ok': true});
        return;
      }
      heldRequests.add(request);
      if (heldRequests.length < unauthorizedBatchSize) return;
      final batch = [...heldRequests];
      heldRequests.clear();
      for (final held in batch) {
        await respond(held, 401, {'message': 'Token expired'});
      }
    });

    storage = _FakeSecureStorage();
    container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        appConfigProvider.overrideWithValue(
          AppConfig(
            environment: AppEnvironment.dev,
            appName: 'Test',
            appVersion: 'test',
            baseUrl: 'http://${server.address.host}:${server.port}',
            enableLogging: false,
          ),
        ),
      ],
    );
    container
        .read(sessionExpiredControllerProvider)
        .stream
        .listen((_) => expiredEvents++);
    dio = container.read(dioProvider);
  });

  tearDown(() async {
    container.dispose();
    await server.close(force: true);
  });

  test('parallel 401s share a single refresh and are all retried', () async {
    unauthorizedBatchSize = 3;

    final responses = await Future.wait([
      for (var i = 0; i < 3; i++) dio.get<dynamic>('/items/$i'),
    ]);

    expect(responses.map((r) => r.statusCode), everyElement(200));
    expect(refreshCalls, 1);
    expect(storage.accessToken, 'new');
    expect(storage.refreshToken, 'refresh_2');
    expect(expiredEvents, 0);
  });

  test(
    'a 401 for an outdated token reuses the already refreshed one',
    () async {
      storage.accessToken = 'new';

      final response = await dio.get<dynamic>(
        '/items/1',
        options: Options(headers: {'Authorization': 'Bearer old'}),
      );

      expect(response.statusCode, 200);
      expect(refreshCalls, 0);
    },
  );

  test('a server error during refresh keeps the session', () async {
    refreshStatus = 503;

    await expectLater(
      dio.get<dynamic>('/items/1'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'statusCode',
          503,
        ),
      ),
    );
    expect(storage.accessToken, 'old');
    expect(storage.refreshToken, 'refresh_1');
    expect(expiredEvents, 0);

    // The next request can refresh once the server has recovered.
    refreshStatus = 200;
    final response = await dio.get<dynamic>('/items/1');
    expect(response.statusCode, 200);
  });

  test(
    'restoreSession keeps tokens when refresh hits a server error',
    () async {
      refreshStatus = 503;

      await expectLater(
        container.read(authRepositoryProvider).restoreSession(),
        throwsA(isA<ServerFailure>()),
      );
      expect(storage.refreshToken, 'refresh_1');
    },
  );

  test('a malformed refresh response keeps the session', () async {
    refreshBody = {};

    await expectLater(
      dio.get<dynamic>('/items/1'),
      throwsA(isA<DioException>()),
    );
    expect(storage.refreshToken, 'refresh_1');
    expect(expiredEvents, 0);
  });

  for (final status in [400, 401, 403]) {
    test('a $status from refresh expires the session once', () async {
      refreshStatus = status;
      unauthorizedBatchSize = 2;

      await Future.wait([
        for (var i = 0; i < 2; i++)
          expectLater(
            dio.get<dynamic>('/items/$i'),
            throwsA(isA<DioException>()),
          ),
      ]);

      expect(refreshCalls, 1);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
      expect(expiredEvents, 1);
    });
  }
}
