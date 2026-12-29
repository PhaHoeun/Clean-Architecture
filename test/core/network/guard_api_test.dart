import 'package:clean_architecture/core/error/app_failure.dart';
import 'package:clean_architecture/core/logging/app_provider_observer.dart';
import 'package:clean_architecture/core/network/dio_error_mapper.dart';
import 'package:clean_architecture/features/products/data/datasources/product_remote_datasource.dart';
import 'package:clean_architecture/features/products/data/repositories/product_repository_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('malformed JSON becomes an UnknownFailure that keeps the cause', () {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{'id': null},
            ),
          ),
        ),
      );
    final repository = ProductRepositoryImpl(ProductRemoteDataSource(dio));

    expect(
      repository.getProductById(1),
      throwsA(
        isA<UnknownFailure>()
            .having((f) => f.cause, 'cause', isA<TypeError>())
            .having((f) => f.message, 'message', startsWith('Something went')),
      ),
    );
  });

  test('maps Dio errors and leaves AppFailures unchanged', () {
    expect(
      guardApi<void>(
        () async => throw DioException.connectionError(
          requestOptions: RequestOptions(),
          reason: 'offline',
        ),
      ),
      throwsA(isA<NetworkFailure>()),
    );
    const failure = ValidationFailure('Invalid');
    expect(guardApi<void>(() async => throw failure), throwsA(same(failure)));
  });

  test('failureMessage never exposes raw errors', () {
    expect(failureMessage(const AuthFailure('Bad login')), 'Bad login');
    expect(
      failureMessage(StateError('internal detail')),
      const UnknownFailure().message,
    );
  });

  test('crash reports receive the original error', () async {
    final reported = <Object>[];
    final cause = StateError('internal detail');
    final provider = FutureProvider<int>(
      (ref) async => throw UnknownFailure.from(cause),
    );
    final container = ProviderContainer(
      retry: (_, _) => null,
      observers: [
        AppProviderObserver(
          enabled: false,
          onError: (error, _) => reported.add(error),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(provider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(reported, [same(cause)]);
  });
}
