import 'package:clean_architecture/core/error/app_failure.dart';
import 'package:clean_architecture/core/storage/local_storage.dart';
import 'package:clean_architecture/features/auth/domain/entities/auth_user.dart';
import 'package:clean_architecture/features/auth/domain/repositories/auth_repository.dart';
import 'package:clean_architecture/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:clean_architecture/features/cart/data/datasources/cart_remote_datasource.dart';
import 'package:clean_architecture/features/cart/data/models/cart_dto.dart';
import 'package:clean_architecture/features/cart/domain/entities/cart.dart';
import 'package:clean_architecture/features/cart/presentation/notifiers/cart_notifier.dart';
import 'package:clean_architecture/features/products/domain/entities/product.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockCartRemoteDataSource extends Mock implements CartRemoteDataSource {}

Product _makeProduct(int id) => Product(
  id: id,
  title: 'Product $id',
  description: '',
  category: 'beauty',
  price: 10,
  discountPercentage: 0,
  rating: 4.5,
  stock: 15,
  thumbnail: '',
  images: const [],
);

void main() {
  const user = AuthUser(
    id: 1,
    username: 'emilys',
    email: '',
    firstName: 'Emily',
    lastName: 'Johnson',
    gender: 'female',
    image: '',
  );

  late _MockCartRemoteDataSource remote;
  late ProviderContainer container;
  late CartNotifier notifier;
  late int addCalls;
  late int? failingCall;

  Cart cart() => container.read(cartNotifierProvider).requireValue;

  Map<int, int> quantities() => {
    for (final item in cart().items) item.productId: item.quantity,
  };

  // Uses the real repository: the lost updates came from its read-edit-save
  // cycle overlapping, which a mocked repository would hide.
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final authRepo = _MockAuthRepository();
    remote = _MockCartRemoteDataSource();
    addCalls = 0;
    failingCall = null;

    when(() => authRepo.restoreSession()).thenAnswer((_) async => user);
    when(() => authRepo.logout()).thenAnswer((_) async {});
    when(() => remote.getUserCart(1)).thenAnswer((_) async => null);
    when(() => remote.addCart(userId: 1, products: any(named: 'products')))
        .thenAnswer((_) async {
          final call = ++addCalls;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          if (call == failingCall) {
            throw DioException.connectionError(
              requestOptions: RequestOptions(),
              reason: 'offline',
            );
          }
          return const CartDto(id: 51, userId: 1);
        });

    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(authRepo),
        cartRemoteDataSourceProvider.overrideWithValue(remote),
      ],
    );
    addTearDown(container.dispose);
    container.listen(cartNotifierProvider, (_, _) {});
    await container.read(authNotifierProvider.future);
    await container.read(cartNotifierProvider.future);
    notifier = container.read(cartNotifierProvider.notifier);
  });

  test('adding products at the same time keeps all of them', () async {
    await Future.wait([
      notifier.addItem(_makeProduct(1)),
      notifier.addItem(_makeProduct(2)),
      notifier.addItem(_makeProduct(1)),
    ]);

    expect(quantities(), {1: 2, 2: 1});
  });

  test('rapid quantity taps add up', () async {
    await notifier.addItem(_makeProduct(1));

    await Future.wait([
      notifier.changeQuantity(1, 1),
      notifier.changeQuantity(1, 1),
      notifier.changeQuantity(1, 1),
      notifier.changeQuantity(1, -1),
    ]);

    expect(quantities(), {1: 3});
  });

  test('decreasing past zero removes the item once', () async {
    await notifier.addItem(_makeProduct(1));

    await Future.wait([
      notifier.changeQuantity(1, -1),
      notifier.changeQuantity(1, -1),
    ]);

    expect(cart().isEmpty, isTrue);
  });

  test('a failed change does not block or undo the others', () async {
    failingCall = 2;

    final first = notifier.addItem(_makeProduct(1));
    final second = expectLater(
      notifier.addItem(_makeProduct(2)),
      throwsA(isA<NetworkFailure>()),
    );
    final third = notifier.addItem(_makeProduct(3));
    await Future.wait([first, second, third]);

    expect(quantities(), {1: 1, 3: 1});
  });

  test('checkout waits for pending changes', () async {
    final adding = notifier.addItem(_makeProduct(1), quantity: 2);
    final receipt = await notifier.checkout();
    await adding;

    expect(receipt.itemCount, 2);
    expect(cart().isEmpty, isTrue);
  });

  test('changes queued before sign-out are dropped', () async {
    final first = notifier.addItem(_makeProduct(1));
    final second = notifier.addItem(_makeProduct(2));
    await container.read(authNotifierProvider.notifier).logout();
    await Future.wait([first, second]);

    expect(addCalls, lessThanOrEqualTo(1));
    expect((await container.read(cartNotifierProvider.future)).isEmpty, isTrue);
  });

  test('a slow initial load does not overwrite an early change', () async {
    when(() => remote.getUserCart(1)).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return null;
    });
    final prefs = container.read(sharedPreferencesProvider);
    await prefs.clear();
    container.invalidate(cartNotifierProvider);
    final loading = container.read(cartNotifierProvider.future);

    await container
        .read(cartNotifierProvider.notifier)
        .addItem(_makeProduct(1));
    await loading;

    expect(quantities(), {1: 1});
  });

  test('refresh reloads the cart from the repository', () async {
    when(() => remote.getUserCart(1)).thenAnswer(
      (_) async => const CartDto(
        id: 5,
        userId: 1,
        products: [CartItemDto(productId: 9, price: 10, quantity: 2)],
      ),
    );
    await container.read(sharedPreferencesProvider).clear();

    await notifier.refresh();

    expect(quantities(), {9: 2});
  });
}
