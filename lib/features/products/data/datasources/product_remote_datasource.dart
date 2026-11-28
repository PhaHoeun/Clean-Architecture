import 'package:dio/dio.dart';

import '../models/product_dto.dart';

class ProductRemoteDataSource {
  const ProductRemoteDataSource(this._dio);

  final Dio _dio;

  Future<ProductPageDto> getProducts({
    String? query,
    String? category,
    int limit = 20,
    int skip = 0,
  }) async {
    final trimmedQuery = query?.trim();
    final String path;
    final Map<String, dynamic> queryParameters = {
      'limit': limit,
      'skip': skip,
    };

    if (trimmedQuery != null && trimmedQuery.isNotEmpty) {
      path = '/products/search';
      queryParameters['q'] = trimmedQuery;
    } else if (category != null && category.isNotEmpty) {
      path = '/products/category/$category';
    } else {
      path = '/products';
    }

    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: queryParameters,
    );
    return ProductPageDto.fromJson(response.data!);
  }

  Future<ProductDto> getProductById(int id) async {
    final response = await _dio.get<Map<String, dynamic>>('/products/$id');
    return ProductDto.fromJson(response.data!);
  }

  Future<List<ProductCategoryDto>> getCategories() async {
    final response = await _dio.get<List<dynamic>>('/products/categories');
    final items = response.data ?? const [];
    return items
        .map(ProductCategoryDto.fromDynamic)
        .where((c) => c.slug.isNotEmpty)
        .toList(growable: false);
  }
}
