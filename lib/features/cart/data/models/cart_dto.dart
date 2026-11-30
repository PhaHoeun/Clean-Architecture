import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_item.dart';

part 'cart_dto.freezed.dart';
part 'cart_dto.g.dart';

@freezed
abstract class CartItemDto with _$CartItemDto {
  const CartItemDto._();

  const factory CartItemDto({
    @JsonKey(name: 'id') required int productId,
    @Default('') String title,
    @Default(0) double price,
    @Default(1) int quantity,
    @Default(0) double total,
    @Default(0) double discountPercentage,
    @Default(0) double discountedTotal,
    @Default('') String thumbnail,
  }) = _CartItemDto;

  factory CartItemDto.fromJson(Map<String, Object?> json) =>
      _$CartItemDtoFromJson(json);

  factory CartItemDto.fromEntity(CartItem item) {
    return CartItemDto(
      productId: item.productId,
      title: item.title,
      price: item.price,
      quantity: item.quantity,
      total: item.total,
      discountPercentage: item.discountPercentage,
      discountedTotal: item.discountedTotal,
      thumbnail: item.thumbnail,
    );
  }

  CartItem toEntity() {
    final computedTotal = total > 0 ? total : price * quantity;
    final computedDiscounted = discountedTotal > 0
        ? discountedTotal
        : (discountPercentage > 0
              ? computedTotal * (1 - discountPercentage / 100)
              : computedTotal);

    return CartItem(
      productId: productId,
      title: title,
      price: price,
      quantity: quantity,
      total: computedTotal,
      discountPercentage: discountPercentage,
      discountedTotal: computedDiscounted,
      thumbnail: thumbnail,
    );
  }
}

@freezed
abstract class CartDto with _$CartDto {
  const CartDto._();

  const factory CartDto({
    int? id,
    @Default(0) int userId,
    @Default(<CartItemDto>[]) List<CartItemDto> products,
    @Default(0) double total,
    @Default(0) double discountedTotal,
    @Default(0) int totalProducts,
    @Default(0) int totalQuantity,
  }) = _CartDto;

  factory CartDto.fromJson(Map<String, Object?> json) =>
      _$CartDtoFromJson(json);

  factory CartDto.fromEntity(Cart cart) {
    return CartDto(
      id: cart.id,
      userId: cart.userId,
      products: cart.items.map(CartItemDto.fromEntity).toList(growable: false),
      total: cart.total,
      discountedTotal: cart.discountedTotal,
      totalProducts: cart.totalProducts,
      totalQuantity: cart.totalQuantity,
    );
  }

  Cart toEntity() {
    return Cart(
      id: id,
      userId: userId,
      items: List.unmodifiable(products.map((e) => e.toEntity())),
      total: total,
      discountedTotal: discountedTotal,
      totalProducts: totalProducts > 0 ? totalProducts : products.length,
      totalQuantity: totalQuantity,
    );
  }
}
