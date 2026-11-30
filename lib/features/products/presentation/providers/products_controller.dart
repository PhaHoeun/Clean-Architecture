import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/product_remote_datasource.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_page.dart';
import '../../domain/repositories/product_repository.dart';

part 'products_controller.freezed.dart';

final productRemoteDataSourceProvider = Provider<ProductRemoteDataSource>((
  ref,
) {
  return ProductRemoteDataSource(ref.watch(dioProvider));
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepositoryImpl(ref.watch(productRemoteDataSourceProvider));
});

final productCategoriesProvider = FutureProvider<List<ProductCategory>>((ref) {
  return ref.watch(productRepositoryProvider).getCategories();
});

final productDetailProvider = FutureProvider.autoDispose.family<Product, int>((
  ref,
  id,
) {
  return ref.watch(productRepositoryProvider).getProductById(id);
});

@freezed
abstract class ProductsFilter with _$ProductsFilter {
  const factory ProductsFilter({@Default('') String query, String? category}) =
      _ProductsFilter;
}

final productsFilterProvider =
    NotifierProvider<ProductsFilterNotifier, ProductsFilter>(
      ProductsFilterNotifier.new,
    );

class ProductsFilterNotifier extends Notifier<ProductsFilter> {
  @override
  ProductsFilter build() => const ProductsFilter();

  void setQuery(String query) {
    if (query == state.query) return;
    state = state.copyWith(query: query);
  }

  void selectCategory(String? category) {
    if (category == state.category) return;
    if (category == null) {
      state = state.copyWith(category: null);
    } else {
      state = state.copyWith(category: category, query: '');
    }
  }

  void clear() {
    state = const ProductsFilter();
  }
}

@freezed
abstract class ProductsState with _$ProductsState {
  const factory ProductsState({
    required List<Product> products,
    required int total,
    required bool hasMore,
    @Default(false) bool isLoadingMore,
  }) = _ProductsState;
}

final productsControllerProvider =
    AsyncNotifierProvider<ProductsController, ProductsState>(
      ProductsController.new,
    );

class ProductsController extends AsyncNotifier<ProductsState> {
  static const _pageSize = 20;

  @override
  Future<ProductsState> build() async {
    final filter = ref.watch(productsFilterProvider);
    final page = await ref
        .watch(productRepositoryProvider)
        .getProducts(
          query: filter.query,
          category: filter.category,
          limit: _pageSize,
          skip: 0,
        );

    return ProductsState(
      products: page.products,
      total: page.total,
      hasMore: page.hasMore,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    final filter = ref.read(productsFilterProvider);

    try {
      final page = await ref
          .read(productRepositoryProvider)
          .getProducts(
            query: filter.query,
            category: filter.category,
            limit: _pageSize,
            skip: current.products.length,
          );
      if (!ref.mounted) return;

      state = AsyncData(
        current.copyWith(
          products: [...current.products, ...page.products],
          total: page.total,
          hasMore: page.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }
}
