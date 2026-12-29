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
  }) {
    return guardApi(() async {
      final dto = await _remoteDataSource.getProducts(
        query: query,
        category: category,
        limit: limit,
        skip: skip,
      );
      return dto.toEntity();
    });
  }

  @override
  Future<Product> getProductById(int id) {
    return guardApi(() async {
      final dto = await _remoteDataSource.getProductById(id);
      return dto.toEntity();
    });
  }

  @override
  Future<List<ProductCategory>> getCategories() {
    return guardApi(() async {
      final dtos = await _remoteDataSource.getCategories();
      return dtos.map((e) => e.toEntity()).toList(growable: false);
    });
  }
}
