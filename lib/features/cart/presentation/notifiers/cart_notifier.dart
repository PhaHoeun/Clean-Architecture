import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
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
    backendPersistsWrites: ref.watch(
      appConfigProvider.select((config) => config.backendPersistsWrites),
    ),
  );
});

final checkoutCartUseCaseProvider = Provider<CheckoutCartUseCase>((ref) {
  return CheckoutCartUseCase(ref.watch(cartRepositoryProvider));
});

class CartNotifier extends AsyncNotifier<Cart> {
  Future<void> _pending = Future.value();

  @override
  Future<Cart> build() async {
    final userId = ref.watch(
      authNotifierProvider.select((auth) => auth.value?.id),
    );
    if (userId == null) {
      return Cart.empty(0);
    }
    final repository = ref.watch(cartRepositoryProvider);
    // Queued so a slow initial load cannot overwrite a change made meanwhile.
    return _enqueue(() => repository.getUserCart(userId));
  }

  /// Reloads the cart, picking up changes made on other devices.
  Future<void> refresh() {
    return _mutateCart((repo, userId) => repo.getUserCart(userId));
  }

  int _requireUserId() {
    final userId = ref.read(authNotifierProvider).value?.id;
    if (userId == null) {
      throw StateError('User must be signed in to modify the cart.');
    }
    return userId;
  }

  /// Runs cart changes one at a time, in call order.
  ///
  /// Each change reads the cart, edits it, and saves it back, so overlapping
  /// changes would overwrite each other. A failed change does not block the
  /// ones queued after it.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (_, _) {});
    return result;
  }

  bool _isCurrentUser(int userId) =>
      ref.mounted && ref.read(authNotifierProvider).value?.id == userId;

  Future<void> _mutateCart(
    Future<Cart> Function(CartRepository repo, int userId) action,
  ) async {
    final userId = _requireUserId();
    await _enqueue(() async {
      // The user may have signed out while this change was queued or running.
      if (!_isCurrentUser(userId)) return;
      final updated = await action(ref.read(cartRepositoryProvider), userId);
      if (!_isCurrentUser(userId)) return;
      state = AsyncData(updated);
    });
  }

  Future<void> addItem(Product product, {int quantity = 1}) {
    return _mutateCart(
      (repo, userId) =>
          repo.addItem(userId: userId, product: product, quantity: quantity),
    );
  }

  /// Adds [delta] (which may be negative) to the item's latest quantity.
  ///
  /// Takes a delta rather than a target so rapid taps add up even when the UI
  /// has not rebuilt yet. Reaching zero removes the item.
  Future<void> changeQuantity(int productId, int delta) {
    return _mutateCart((repo, userId) async {
      final cart = state.value ?? await repo.getUserCart(userId);
      for (final item in cart.items) {
        if (item.productId == productId) {
          return repo.updateQuantity(
            userId: userId,
            productId: productId,
            quantity: item.quantity + delta,
          );
        }
      }
      return cart;
    });
  }

  Future<void> removeItem(int productId) {
    return _mutateCart(
      (repo, userId) => repo.removeItem(userId: userId, productId: productId),
    );
  }

  Future<void> clearCart() {
    return _mutateCart((repo, userId) => repo.clearCart(userId: userId));
  }

  Future<OrderReceipt> checkout() {
    return _enqueue(() async {
      final current = state.value ?? Cart.empty(_requireUserId());
      final receipt = await ref
          .read(checkoutCartUseCaseProvider)
          .execute(current);
      if (_isCurrentUser(current.userId)) {
        state = AsyncData(Cart.empty(current.userId));
      }
      return receipt;
    });
  }
}

final cartNotifierProvider = AsyncNotifierProvider<CartNotifier, Cart>(
  CartNotifier.new,
);

final cartTotalQuantityProvider = Provider<int>((ref) {
  return ref.watch(cartNotifierProvider).value?.totalQuantity ?? 0;
});
