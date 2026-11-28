import 'package:clean_architecture/features/products/domain/entities/product.dart';
import 'package:clean_architecture/features/products/domain/entities/product_page.dart';
import 'package:clean_architecture/features/products/domain/repositories/product_repository.dart';
import 'package:clean_architecture/features/products/presentation/providers/products_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockProductRepository extends Mock implements ProductRepository {}

Product _makeProduct(int id) => Product(
      id: id,
      title: 'Product $id',
      description: 'Description $id',
      category: 'beauty',
      price: 10.0 * id,
      discountPercentage: 10,
      rating: 4.5,
      stock: 15,
      thumbnail: '',
      images: const [],
    );

void main() {
  late MockProductRepository mockRepo;

  setUp(() {
    mockRepo = MockProductRepository();
  });

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [
        productRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('loads initial page and supports loadMore pagination', () async {
    when(
      () => mockRepo.getProducts(query: '', category: null, limit: 20, skip: 0),
    ).thenAnswer(
      (_) async => ProductPage(
        products: [_makeProduct(1), _makeProduct(2)],
        total: 3,
        skip: 0,
        limit: 20,
      ),
    );
    when(
      () => mockRepo.getProducts(query: '', category: null, limit: 20, skip: 2),
    ).thenAnswer(
      (_) async => ProductPage(
        products: [_makeProduct(3)],
        total: 3,
        skip: 2,
        limit: 20,
      ),
    );

    final container = createContainer();
    final initial = await container.read(productsControllerProvider.future);
    expect(initial.products.length, 2);
    expect(initial.hasMore, isTrue);

    await container.read(productsControllerProvider.notifier).loadMore();
    final afterLoadMore = container.read(productsControllerProvider).value!;
    expect(afterLoadMore.products.length, 3);
    expect(afterLoadMore.hasMore, isFalse);
  });

  test('changing search query reloads products', () async {
    when(
      () => mockRepo.getProducts(query: '', category: null, limit: 20, skip: 0),
    ).thenAnswer(
      (_) async => ProductPage(
        products: [_makeProduct(1)],
        total: 1,
        skip: 0,
        limit: 20,
      ),
    );
    when(
      () => mockRepo.getProducts(
        query: 'phone',
        category: null,
        limit: 20,
        skip: 0,
      ),
    ).thenAnswer(
      (_) async => ProductPage(
        products: [_makeProduct(9)],
        total: 1,
        skip: 0,
        limit: 20,
      ),
    );

    final container = createContainer();
    await container.read(productsControllerProvider.future);

    container.read(productsFilterProvider.notifier).setQuery('phone');
    final filtered = await container.read(productsControllerProvider.future);

    expect(filtered.products.single.id, 9);
  });
}
