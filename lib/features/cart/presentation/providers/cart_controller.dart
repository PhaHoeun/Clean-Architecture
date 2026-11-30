import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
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

final cartControllerProvider = AsyncNotifierProvider<CartController, Cart>(
  CartController.new,
);

final cartTotalQuantityProvider = Provider<int>((ref) {
  return ref.watch(cartControllerProvider).value?.totalQuantity ?? 0;
});

class CartController extends AsyncNotifier<Cart> {
  @override
  Future<Cart> build() async {
    final userId = ref.watch(
      authControllerProvider.select((auth) => auth.value?.id),
    );
    if (userId == null) {
      return Cart.empty(0);
    }
    return ref.watch(cartRepositoryProvider).getUserCart(userId);
  }

  int _requireUserId() {
    final userId = ref.read(authControllerProvider).value?.id;
    if (userId == null) {
      throw StateError('User must be signed in to modify the cart.');
    }
    return userId;
  }

  Future<void> addItem(Product product, {int quantity = 1}) async {
    final userId = _requireUserId();
    final updated = await ref
        .read(cartRepositoryProvider)
        .addItem(userId: userId, product: product, quantity: quantity);
    if (!ref.mounted) return;
    state = AsyncData(updated);
  }

  Future<void> updateQuantity(int productId, int quantity) async {
    final userId = _requireUserId();
    final updated = await ref
        .read(cartRepositoryProvider)
        .updateQuantity(
          userId: userId,
          productId: productId,
          quantity: quantity,
        );
    if (!ref.mounted) return;
    state = AsyncData(updated);
  }

  Future<void> removeItem(int productId) async {
    final userId = _requireUserId();
    final updated = await ref
        .read(cartRepositoryProvider)
        .removeItem(userId: userId, productId: productId);
    if (!ref.mounted) return;
    state = AsyncData(updated);
  }

  Future<void> clearCart() async {
    final userId = _requireUserId();
    final updated = await ref
        .read(cartRepositoryProvider)
        .clearCart(userId: userId);
    if (!ref.mounted) return;
    state = AsyncData(updated);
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
