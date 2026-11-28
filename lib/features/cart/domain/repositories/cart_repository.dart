import '../../../products/domain/entities/product.dart';
import '../entities/cart.dart';

abstract interface class CartRepository {
  Future<Cart> getUserCart(int userId);

  Future<Cart> addItem({
    required int userId,
    required Product product,
    int quantity = 1,
  });

  Future<Cart> updateQuantity({
    required int userId,
    required int productId,
    required int quantity,
  });

  Future<Cart> removeItem({
    required int userId,
    required int productId,
  });

  Future<Cart> clearCart({required int userId});
}
