import 'package:clean_architecture/core/storage/local_storage.dart';
import 'package:clean_architecture/features/cart/data/datasources/cart_remote_datasource.dart';
import 'package:clean_architecture/features/cart/data/models/cart_dto.dart';
import 'package:clean_architecture/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:clean_architecture/features/products/domain/entities/product.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockCartRemoteDataSource extends Mock implements CartRemoteDataSource {}

void main() {
  late MockCartRemoteDataSource mockRemote;
  late LocalStorage storage;
  late CartRepositoryImpl repository;

  const sampleProduct = Product(
    id: 1,
    title: 'Mascara',
    description: 'Sample',
    category: 'beauty',
    price: 20,
    discountPercentage: 10,
    rating: 4.8,
    stock: 10,
    thumbnail: '',
    images: [],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = LocalStorage(prefs);
    mockRemote = MockCartRemoteDataSource();
    repository = CartRepositoryImpl(
      remoteDataSource: mockRemote,
      localStorage: storage,
    );
  });

  test(
    'addItem creates remote cart and increments existing product quantity',
    () async {
      when(() => mockRemote.getUserCart(1)).thenAnswer((_) async => null);
      when(
        () => mockRemote.addCart(userId: 1, products: any(named: 'products')),
      ).thenAnswer(
        (_) async => const CartDto(
          id: 51,
          userId: 1,
          products: [],
          total: 20,
          discountedTotal: 18,
          totalProducts: 1,
          totalQuantity: 1,
        ),
      );

      final firstCart = await repository.addItem(
        userId: 1,
        product: sampleProduct,
      );
      expect(firstCart.totalQuantity, 1);
      expect(firstCart.total, 20);
      expect(firstCart.discountedTotal, 18);

      final secondCart = await repository.addItem(
        userId: 1,
        product: sampleProduct,
        quantity: 2,
      );
      expect(secondCart.totalQuantity, 3);
      expect(secondCart.total, 60);
      expect(secondCart.discountedTotal, 54);
    },
  );

  test('clearCart resets cart to empty', () async {
    when(() => mockRemote.getUserCart(1)).thenAnswer((_) async => null);
    when(() => mockRemote.addCart(userId: 1, products: any(named: 'products')))
        .thenAnswer(
          (_) async => const CartDto(
            id: 51,
            userId: 1,
            products: [],
            total: 20,
            discountedTotal: 18,
            totalProducts: 1,
            totalQuantity: 1,
          ),
        );

    await repository.addItem(userId: 1, product: sampleProduct);
    final cleared = await repository.clearCart(userId: 1);

    expect(cleared.isEmpty, isTrue);
    expect(cleared.totalQuantity, 0);
  });
}
