import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/app_failure.dart';
import '../entities/cart.dart';
import '../repositories/cart_repository.dart';

part 'checkout_cart_usecase.freezed.dart';

@freezed
abstract class OrderReceipt with _$OrderReceipt {
  const factory OrderReceipt({
    required String orderId,
    required int itemCount,
    required double subtotal,
    required double discountSavings,
    required double finalTotal,
    required DateTime createdAt,
  }) = _OrderReceipt;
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
