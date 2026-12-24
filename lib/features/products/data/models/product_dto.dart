import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../../domain/entities/product_page.dart';

part 'product_dto.freezed.dart';
part 'product_dto.g.dart';

@freezed
abstract class ProductDto with _$ProductDto {
  const ProductDto._();

  const factory ProductDto({
    required int id,
    @Default('') String title,
    @Default('') String description,
    @Default('') String category,
    @Default(0) double price,
    @Default(0) double discountPercentage,
    @Default(0) double rating,
    @Default(0) int stock,
    @Default('') String thumbnail,
    @Default(<String>[]) List<String> images,
    String? brand,
  }) = _ProductDto;

  factory ProductDto.fromJson(Map<String, Object?> json) =>
      _$ProductDtoFromJson(json);

  Product toEntity() {
    return Product(
      id: id,
      title: title,
      description: description,
      category: category,
      price: price,
      discountPercentage: discountPercentage,
      rating: rating,
      stock: stock,
      thumbnail: thumbnail,
      images: images,
      brand: brand,
    );
  }
}

@freezed
abstract class ProductPageDto with _$ProductPageDto {
  const ProductPageDto._();

  const factory ProductPageDto({
    @Default(<ProductDto>[]) List<ProductDto> products,
    @Default(0) int total,
    @Default(0) int skip,
    @Default(0) int limit,
  }) = _ProductPageDto;

  factory ProductPageDto.fromJson(Map<String, Object?> json) =>
      _$ProductPageDtoFromJson(json);

  ProductPage toEntity() {
    return ProductPage(
      products: products.map((e) => e.toEntity()).toList(growable: false),
      total: total,
      skip: skip,
      limit: limit,
    );
  }
}

class ProductCategoryDto {
  const ProductCategoryDto({required this.slug, required this.name});

  factory ProductCategoryDto.fromDynamic(Object? raw) {
    if (raw is Map<String, dynamic>) {
      final slug = raw['slug'] as String? ?? '';
      final name = raw['name'] as String? ?? slug;
      return ProductCategoryDto(slug: slug, name: name);
    }
    final text = raw?.toString() ?? '';
    return ProductCategoryDto(slug: text, name: text);
  }

  final String slug;
  final String name;

  ProductCategory toEntity() => ProductCategory(slug: slug, name: name);
}
