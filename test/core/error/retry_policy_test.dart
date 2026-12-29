import 'package:clean_architecture/core/error/app_failure.dart';
import 'package:clean_architecture/core/error/retry_policy.dart';
import 'package:clean_architecture/features/products/domain/repositories/product_repository.dart';
import 'package:clean_architecture/features/products/presentation/notifiers/products_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockProductRepository extends Mock implements ProductRepository {}

void main() {
  test('retries offline and 5xx failures twice', () {
    for (final failure in const [
      NetworkFailure(),
      ServerFailure('Unavailable', statusCode: 503),
    ]) {
      expect(
        retryTransientFailures(0, failure),
        const Duration(milliseconds: 500),
      );
      expect(retryTransientFailures(1, failure), const Duration(seconds: 1));
      expect(retryTransientFailures(2, failure), isNull);
    }
  });

  test('never retries permanent failures', () {
    for (final error in [
      const ServerFailure('Not found', statusCode: 404),
      const AuthFailure(),
      const ValidationFailure('Invalid'),
      const UnknownFailure(),
      StateError('bug'),
    ]) {
      expect(retryTransientFailures(0, error), isNull);
    }
  });

  test('a missing product shows its error right away', () async {
    final repository = _MockProductRepository();
    when(() => repository.getProductById(1)).thenAnswer(
      (_) async => throw const ServerFailure('Not found', statusCode: 404),
    );
    final container = ProviderContainer(
      retry: retryTransientFailures,
      overrides: [productRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.listen(productDetailProvider(1), (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final state = container.read(productDetailProvider(1));
    expect(state.hasError, isTrue);
    expect(state.isLoading, isFalse);
    verify(() => repository.getProductById(1)).called(1);
  });
}
