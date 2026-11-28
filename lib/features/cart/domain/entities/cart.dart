import 'package:freezed_annotation/freezed_annotation.dart';

import 'cart_item.dart';

part 'cart.freezed.dart';

@freezed
abstract class Cart with _$Cart {
  const Cart._();

  const factory Cart({
    required int? id,
    required int userId,
    required List<CartItem> items,
    required double total,
    required double discountedTotal,
    required int totalProducts,
    required int totalQuantity,
  }) = _Cart;

  factory Cart.empty(int userId) {
    return Cart(
      id: null,
      userId: userId,
      items: const [],
      total: 0,
      discountedTotal: 0,
      totalProducts: 0,
      totalQuantity: 0,
    );
  }

  factory Cart.fromItems({
    required int? id,
    required int userId,
    required List<CartItem> items,
  }) {
    var total = 0.0;
    var discountedTotal = 0.0;
    var totalQuantity = 0;

    for (final item in items) {
      total += item.total;
      discountedTotal += item.discountedTotal;
      totalQuantity += item.quantity;
    }

    return Cart(
      id: id,
      userId: userId,
      items: List.unmodifiable(items),
      total: total,
      discountedTotal: discountedTotal,
      totalProducts: items.length,
      totalQuantity: totalQuantity,
    );
  }

  bool get isEmpty => items.isEmpty;
}
