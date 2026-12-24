import 'package:clean_architecture/app.dart';
import 'package:clean_architecture/core/router/app_router.dart';
import 'package:clean_architecture/core/storage/local_storage.dart';
import 'package:clean_architecture/features/auth/domain/entities/auth_user.dart';
import 'package:clean_architecture/features/auth/domain/repositories/auth_repository.dart';
import 'package:clean_architecture/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:clean_architecture/features/cart/domain/entities/cart.dart';
import 'package:clean_architecture/features/cart/domain/repositories/cart_repository.dart';
import 'package:clean_architecture/features/cart/presentation/notifiers/cart_notifier.dart';
import 'package:clean_architecture/features/products/domain/entities/product.dart';
import 'package:clean_architecture/features/products/domain/entities/product_category.dart';
import 'package:clean_architecture/features/products/domain/entities/product_page.dart';
import 'package:clean_architecture/features/products/domain/repositories/product_repository.dart';
import 'package:clean_architecture/features/products/presentation/notifiers/products_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockProductRepository extends Mock implements ProductRepository {}

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  const user = AuthUser(
    id: 1,
    username: 'emilys',
    email: 'emily.johnson@x.dummyjson.com',
    firstName: 'Emily',
    lastName: 'Johnson',
    gender: 'female',
    image: '',
  );

  const product = Product(
    id: 1,
    title: 'Essence Mascara',
    description: 'Mascara',
    category: 'beauty',
    price: 9.99,
    discountPercentage: 0,
    rating: 4.9,
    stock: 5,
    thumbnail: '',
    images: [],
  );

  testWidgets('unauthenticated user can sign in, switch tabs, and handle 404', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final authRepo = _MockAuthRepository();
    final productRepo = _MockProductRepository();
    final cartRepo = _MockCartRepository();

    when(() => authRepo.restoreSession()).thenAnswer((_) async => null);
    when(() => authRepo.login(username: 'emilys', password: 'emilyspass'))
        .thenAnswer((_) async => user);
    when(
      () => productRepo.getProducts(
        query: any(named: 'query'),
        category: any(named: 'category'),
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    ).thenAnswer(
      (_) async =>
          const ProductPage(products: [product], total: 1, skip: 0, limit: 20),
    );
    when(() => productRepo.getCategories()).thenAnswer(
      (_) async => const [ProductCategory(slug: 'beauty', name: 'Beauty')],
    );
    when(() => cartRepo.getUserCart(1)).thenAnswer((_) async => Cart.empty(1));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(authRepo),
          productRepositoryProvider.overrideWithValue(productRepo),
          cartRepositoryProvider.overrideWithValue(cartRepo),
        ],
        child: const CleanShopApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Clean Shop'), findsOneWidget);
    expect(find.text('Essence Mascara'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Emily Johnson'), findsOneWidget);

    // Unknown route displays the custom 404 screen and recovers back to Shop.
    tester.container().read(appRouterProvider).go('/does-not-exist');
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Back to Shop'));
    await tester.pumpAndSettle();
    expect(find.text('Clean Shop'), findsOneWidget);
  });
}
