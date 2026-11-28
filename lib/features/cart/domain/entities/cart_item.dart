import 'package:freezed_annotation/freezed_annotation.dart';

part 'cart_item.freezed.dart';

@freezed
abstract class CartItem with _$CartItem {
  const CartItem._();

  const factory CartItem({
    required int productId,
    required String title,
    required double price,
    required int quantity,
    required double total,
    required double discountPercentage,
    required double discountedTotal,
    required String thumbnail,
  }) = _CartItem;

  CartItem withQuantity(int nextQuantity) {
    final nextTotal = price * nextQuantity;
    final nextDiscountedTotal = discountPercentage > 0
        ? nextTotal * (1 - discountPercentage / 100)
        : nextTotal;
    return copyWith(
      quantity: nextQuantity,
      total: nextTotal,
      discountedTotal: nextDiscountedTotal,
    );
  }
}
