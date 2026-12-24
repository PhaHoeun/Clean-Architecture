import '../../../../core/error/app_failure.dart';
import '../entities/cart.dart';
import '../repositories/cart_repository.dart';

class OrderReceipt {
  const OrderReceipt({
    required this.orderId,
    required this.itemCount,
    required this.subtotal,
    required this.discountSavings,
    required this.finalTotal,
    required this.createdAt,
  });

  final String orderId;
  final int itemCount;
  final double subtotal;
  final double discountSavings;
  final double finalTotal;
  final DateTime createdAt;
}

/// Example selective UseCase for multi-step domain logic (validation + totals +
/// repository mutation). Simple CRUD calls repositories directly.
class CheckoutCartUseCase {
  const CheckoutCartUseCase(this._cartRepository);

  final CartRepository _cartRepository;

  Future<OrderReceipt> execute(Cart cart) async {
    if (cart.isEmpty) {
      throw const ValidationFailure('Cannot checkout an empty cart.');
    }

    final savings = (cart.total - cart.discountedTotal).clamp(0.0, cart.total);
    final now = DateTime.now();
    final orderId = 'ORD-${now.millisecondsSinceEpoch}';

    await _cartRepository.clearCart(userId: cart.userId);

    return OrderReceipt(
      orderId: orderId,
      itemCount: cart.totalQuantity,
      subtotal: cart.total,
      discountSavings: savings,
      finalTotal: cart.discountedTotal,
      createdAt: now,
    );
  }
}
