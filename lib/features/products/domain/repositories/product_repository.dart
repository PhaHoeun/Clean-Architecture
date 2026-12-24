import '../entities/product.dart';
import '../entities/product_category.dart';
import '../entities/product_page.dart';

abstract interface class ProductRepository {
  Future<ProductPage> getProducts({
    String? query,
    String? category,
    int limit = 20,
    int skip = 0,
  });

  Future<Product> getProductById(int id);

  Future<List<ProductCategory>> getCategories();
}
