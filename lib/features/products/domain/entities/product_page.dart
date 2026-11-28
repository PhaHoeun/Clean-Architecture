import 'package:freezed_annotation/freezed_annotation.dart';

import 'product.dart';

part 'product_page.freezed.dart';

@freezed
abstract class ProductCategory with _$ProductCategory {
  const factory ProductCategory({
    required String slug,
    required String name,
  }) = _ProductCategory;
}

@freezed
abstract class ProductPage with _$ProductPage {
  const ProductPage._();

  const factory ProductPage({
    required List<Product> products,
    required int total,
    required int skip,
    required int limit,
  }) = _ProductPage;

  bool get hasMore => skip + products.length < total;
}
