import 'package:clean_architecture/core/error/app_failure.dart';
import 'package:clean_architecture/core/storage/local_storage.dart';
import 'package:clean_architecture/features/cart/data/datasources/cart_remote_datasource.dart';
import 'package:clean_architecture/features/cart/data/models/cart_dto.dart';
import 'package:clean_architecture/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:clean_architecture/features/products/domain/entities/product.dart';
import 'package:dio/dio.dart';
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
      backendPersistsWrites: false,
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

  test('DummyJSON: cached cart wins over the server copy', () async {
    when(() => mockRemote.getUserCart(1)).thenAnswer((_) async => null);

    await repository.getUserCart(1);
    await repository.getUserCart(1);

    verify(() => mockRemote.getUserCart(1)).called(1);
  });

  group('with a backend that saves carts', () {
    CartDto serverCart(Map<int, int> quantities) => CartDto(
      id: 900,
      userId: 1,
      products: [
        for (final MapEntry(:key, :value) in quantities.entries)
          CartItemDto(productId: key, price: 10, quantity: value),
      ],
    );

    DioException failure({int? status}) {
      final options = RequestOptions();
      if (status == null) {
        return DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        );
      }
      return DioException.badResponse(
        statusCode: status,
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: status),
      );
    }

    setUp(() {
      repository = CartRepositoryImpl(
        remoteDataSource: mockRemote,
        localStorage: storage,
        backendPersistsWrites: true,
      );
      when(() => mockRemote.getUserCart(1))
          .thenAnswer((_) async => serverCart({7: 1}));
    });

    test('each load returns the latest server cart', () async {
      await repository.getUserCart(1);
      when(() => mockRemote.getUserCart(1))
          .thenAnswer((_) async => serverCart({7: 4}));

      final cart = await repository.getUserCart(1);

      expect(cart.items.single.quantity, 4);
    });

    test('falls back to the cached cart on transient failures', () async {
      await repository.getUserCart(1);

      for (final error in [failure(), failure(status: 503)]) {
        when(() => mockRemote.getUserCart(1)).thenThrow(error);
        final cart = await repository.getUserCart(1);
        expect(cart.items.single.productId, 7);
      }
    });

    test('does not hide an expired session behind the cache', () async {
      await repository.getUserCart(1);
      when(() => mockRemote.getUserCart(1)).thenThrow(failure(status: 401));

      await expectLater(repository.getUserCart(1), throwsA(isA<AuthFailure>()));
    });

    test('offline without a cached cart reports the failure', () async {
      when(() => mockRemote.getUserCart(1)).thenThrow(failure());

      await expectLater(
        repository.getUserCart(1),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('changes are applied on top of the latest server cart', () async {
      await repository.getUserCart(1);
      when(() => mockRemote.getUserCart(1))
          .thenAnswer((_) async => serverCart({7: 1, 8: 2}));
      when(
        () => mockRemote.updateCart(
          cartId: 900,
          products: any(named: 'products'),
        ),
      ).thenAnswer((_) async => serverCart({}));

      await repository.addItem(userId: 1, product: sampleProduct);

      verify(
        () => mockRemote.updateCart(
          cartId: 900,
          products: [
            {'id': 7, 'quantity': 1},
            {'id': 8, 'quantity': 2},
            {'id': 1, 'quantity': 1},
          ],
        ),
      ).called(1);
    });

    test('recreates the cart when it no longer exists on the server', () async {
      when(
        () => mockRemote.updateCart(
          cartId: 900,
          products: any(named: 'products'),
        ),
      ).thenThrow(failure(status: 404));
      when(
        () => mockRemote.addCart(userId: 1, products: any(named: 'products')),
      ).thenAnswer((_) async => const CartDto(id: 901, userId: 1));

      final cart = await repository.addItem(userId: 1, product: sampleProduct);

      expect(cart.id, 901);
      expect(cart.items, hasLength(2));
    });

    test('clearCart deletes the cart on the server', () async {
      when(() => mockRemote.deleteCart(900)).thenAnswer((_) async {});

      await repository.clearCart(userId: 1);

      verify(() => mockRemote.deleteCart(900)).called(1);
    });
  });
}
