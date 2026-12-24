import 'package:dio/dio.dart';

import '../../../../core/network/dio_error_mapper.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../../domain/entities/product_page.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_remote_datasource.dart';

class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl(this._remoteDataSource);

  final ProductRemoteDataSource _remoteDataSource;

  @override
  Future<ProductPage> getProducts({
    String? query,
    String? category,
    int limit = 20,
    int skip = 0,
  }) async {
    try {
      final dto = await _remoteDataSource.getProducts(
        query: query,
        category: category,
        limit: limit,
        skip: skip,
      );
      return dto.toEntity();
    } on DioException catch (error) {
      throw mapDioError(error);
    }
  }

  @override
  Future<Product> getProductById(int id) async {
    try {
      final dto = await _remoteDataSource.getProductById(id);
      return dto.toEntity();
    } on DioException catch (error) {
      throw mapDioError(error);
    }
  }

  @override
  Future<List<ProductCategory>> getCategories() async {
    try {
      final dtos = await _remoteDataSource.getCategories();
      return dtos.map((e) => e.toEntity()).toList(growable: false);
    } on DioException catch (error) {
      throw mapDioError(error);
    }
  }
}
