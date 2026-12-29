import 'package:clean_architecture/features/products/domain/entities/product.dart';
import 'package:clean_architecture/features/products/domain/entities/product_page.dart';
import 'package:clean_architecture/features/products/domain/repositories/product_repository.dart';
import 'package:clean_architecture/features/products/presentation/notifiers/products_notifier.dart';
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
      overrides: [productRepositoryProvider.overrideWithValue(mockRepo)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('loads initial page and supports loadMore pagination', () async {
    when(
      () =>
          mockRepo.getProducts(query: null, category: null, limit: 20, skip: 0),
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
    final initial = await container.read(productsNotifierProvider.future);
    expect(initial.products.length, 2);
    expect(initial.hasMore, isTrue);

    await container.read(productsNotifierProvider.notifier).loadMore();
    final afterLoadMore = container.read(productsNotifierProvider).value!;
    expect(afterLoadMore.products.length, 3);
    expect(afterLoadMore.hasMore, isFalse);
  });

  test('changing search query and category reloads products', () async {
    when(
      () =>
          mockRepo.getProducts(query: null, category: null, limit: 20, skip: 0),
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
    when(
      () => mockRepo.getProducts(
        query: '',
        category: 'beauty',
        limit: 20,
        skip: 0,
      ),
    ).thenAnswer(
      (_) async => ProductPage(
        products: [_makeProduct(4)],
        total: 1,
        skip: 0,
        limit: 20,
      ),
    );

    final container = createContainer();
    await container.read(productsNotifierProvider.future);

    final controller = container.read(productsNotifierProvider.notifier);
    await controller.setQuery('phone');
    expect(
      container.read(productsNotifierProvider).value!.products.single.id,
      9,
    );

    await controller.selectCategory('beauty');
    final byCategory = container.read(productsNotifierProvider).value!;
    expect(byCategory.products.single.id, 4);
    expect(byCategory.query, isEmpty);
    expect(byCategory.category, 'beauty');
  });
}
