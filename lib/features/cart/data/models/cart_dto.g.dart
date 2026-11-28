// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CartItemDto _$CartItemDtoFromJson(Map<String, dynamic> json) => _CartItemDto(
  productId: (json['id'] as num).toInt(),
  title: json['title'] as String? ?? '',
  price: (json['price'] as num?)?.toDouble() ?? 0,
  quantity: (json['quantity'] as num?)?.toInt() ?? 1,
  total: (json['total'] as num?)?.toDouble() ?? 0,
  discountPercentage: (json['discountPercentage'] as num?)?.toDouble() ?? 0,
  discountedTotal: (json['discountedTotal'] as num?)?.toDouble() ?? 0,
  thumbnail: json['thumbnail'] as String? ?? '',
);

Map<String, dynamic> _$CartItemDtoToJson(_CartItemDto instance) =>
    <String, dynamic>{
      'id': instance.productId,
      'title': instance.title,
      'price': instance.price,
      'quantity': instance.quantity,
      'total': instance.total,
      'discountPercentage': instance.discountPercentage,
      'discountedTotal': instance.discountedTotal,
      'thumbnail': instance.thumbnail,
    };

_CartDto _$CartDtoFromJson(Map<String, dynamic> json) => _CartDto(
  id: (json['id'] as num?)?.toInt(),
  userId: (json['userId'] as num?)?.toInt() ?? 0,
  products:
      (json['products'] as List<dynamic>?)
          ?.map((e) => CartItemDto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <CartItemDto>[],
  total: (json['total'] as num?)?.toDouble() ?? 0,
  discountedTotal: (json['discountedTotal'] as num?)?.toDouble() ?? 0,
  totalProducts: (json['totalProducts'] as num?)?.toInt() ?? 0,
  totalQuantity: (json['totalQuantity'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$CartDtoToJson(_CartDto instance) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'products': instance.products,
  'total': instance.total,
  'discountedTotal': instance.discountedTotal,
  'totalProducts': instance.totalProducts,
  'totalQuantity': instance.totalQuantity,
};
