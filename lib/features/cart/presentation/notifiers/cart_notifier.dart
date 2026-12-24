import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../auth/presentation/notifiers/auth_notifier.dart';
import '../../../products/domain/entities/product.dart';
import '../../data/datasources/cart_remote_datasource.dart';
import '../../data/repositories/cart_repository_impl.dart';
import '../../domain/entities/cart.dart';
import '../../domain/repositories/cart_repository.dart';
import '../../domain/usecases/checkout_cart_usecase.dart';

final cartRemoteDataSourceProvider = Provider<CartRemoteDataSource>((ref) {
  return CartRemoteDataSource(ref.watch(dioProvider));
});

final cartRepositoryProvider = Provider<CartRepository>((ref) {
  return CartRepositoryImpl(
    remoteDataSource: ref.watch(cartRemoteDataSourceProvider),
    localStorage: ref.watch(localStorageProvider),
  );
});

final checkoutCartUseCaseProvider = Provider<CheckoutCartUseCase>((ref) {
  return CheckoutCartUseCase(ref.watch(cartRepositoryProvider));
});

class CartNotifier extends AsyncNotifier<Cart> {
  @override
  Future<Cart> build() async {
    final userId = ref.watch(
      authNotifierProvider.select((auth) => auth.value?.id),
    );
    if (userId == null) {
      return Cart.empty(0);
    }
    return ref.watch(cartRepositoryProvider).getUserCart(userId);
  }

  int _requireUserId() {
    final userId = ref.read(authNotifierProvider).value?.id;
    if (userId == null) {
      throw StateError('User must be signed in to modify the cart.');
    }
    return userId;
  }

  Future<void> _mutateCart(
    Future<Cart> Function(CartRepository repo, int userId) action,
  ) async {
    final userId = _requireUserId();
    final updated = await action(ref.read(cartRepositoryProvider), userId);
    if (!ref.mounted) return;
    state = AsyncData(updated);
  }

  Future<void> addItem(Product product, {int quantity = 1}) {
    return _mutateCart(
      (repo, userId) =>
          repo.addItem(userId: userId, product: product, quantity: quantity),
    );
  }

  Future<void> updateQuantity(int productId, int quantity) {
    return _mutateCart(
      (repo, userId) => repo.updateQuantity(
        userId: userId,
        productId: productId,
        quantity: quantity,
      ),
    );
  }

  Future<void> removeItem(int productId) {
    return _mutateCart(
      (repo, userId) => repo.removeItem(userId: userId, productId: productId),
    );
  }

  Future<void> clearCart() {
    return _mutateCart((repo, userId) => repo.clearCart(userId: userId));
  }

  Future<OrderReceipt> checkout() async {
    final current = state.value ?? Cart.empty(_requireUserId());
    final receipt = await ref
        .read(checkoutCartUseCaseProvider)
        .execute(current);
    if (ref.mounted) {
      state = AsyncData(Cart.empty(current.userId));
    }
    return receipt;
  }
}

final cartNotifierProvider = AsyncNotifierProvider<CartNotifier, Cart>(
  CartNotifier.new,
);

final cartTotalQuantityProvider = Provider<int>((ref) {
  return ref.watch(cartNotifierProvider).value?.totalQuantity ?? 0;
});
