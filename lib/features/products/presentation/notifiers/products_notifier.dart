import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/product_remote_datasource.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../../domain/repositories/product_repository.dart';

part 'products_notifier.freezed.dart';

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
abstract class ProductsState with _$ProductsState {
  const ProductsState._();

  const factory ProductsState({
    required List<Product> products,
    required int total,
    required bool hasMore,
    @Default(false) bool isLoadingMore,
    @Default(false) bool isFiltering,
    @Default('') String query,
    String? category,
  }) = _ProductsState;

  bool get hasActiveFilter => query.isNotEmpty || category != null;
}

class ProductsNotifier extends AsyncNotifier<ProductsState> {
  static const _pageSize = 20;
  int _requestId = 0;

  @override
  Future<ProductsState> build() async {
    final page = await ref
        .watch(productRepositoryProvider)
        .getProducts(limit: _pageSize, skip: 0);

    return ProductsState(
      products: page.products,
      total: page.total,
      hasMore: page.hasMore,
    );
  }

  Future<void> setQuery(String query) async {
    final current = state.value;
    if (current != null && query == current.query) return;
    await _loadFirstPage(query: query, category: current?.category);
  }

  Future<void> selectCategory(String? category) async {
    final current = state.value;
    if (current != null && category == current.category) return;
    final nextQuery = category == null ? (current?.query ?? '') : '';
    await _loadFirstPage(query: nextQuery, category: category);
  }

  Future<void> clearFilters() async {
    final current = state.value;
    if (current != null && !current.hasActiveFilter) return;
    await _loadFirstPage(query: '', category: null);
  }

  Future<void> refresh() async {
    final current = state.value;
    if (current == null) {
      ref.invalidateSelf();
      await future;
      return;
    }
    await _loadFirstPage(
      query: current.query,
      category: current.category,
      showFilteringIndicator: false,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    final requestId = _requestId;
    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final page = await ref
          .read(productRepositoryProvider)
          .getProducts(
            query: current.query,
            category: current.category,
            limit: _pageSize,
            skip: current.products.length,
          );
      if (!ref.mounted || requestId != _requestId) return;

      state = AsyncData(
        current.copyWith(
          products: [...current.products, ...page.products],
          total: page.total,
          hasMore: page.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (_) {
      if (!ref.mounted || requestId != _requestId) return;
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _loadFirstPage({
    required String query,
    required String? category,
    bool showFilteringIndicator = true,
  }) async {
    final requestId = ++_requestId;
    final current = state.value;

    if (current != null) {
      state = AsyncData(
        current.copyWith(
          query: query,
          category: category,
          isFiltering: showFilteringIndicator,
          isLoadingMore: false,
        ),
      );
    } else {
      state = const AsyncLoading();
    }

    try {
      final page = await ref
          .read(productRepositoryProvider)
          .getProducts(
            query: query,
            category: category,
            limit: _pageSize,
            skip: 0,
          );
      if (!ref.mounted || requestId != _requestId) return;

      state = AsyncData(
        ProductsState(
          products: page.products,
          total: page.total,
          hasMore: page.hasMore,
          query: query,
          category: category,
        ),
      );
    } catch (error, stackTrace) {
      if (!ref.mounted || requestId != _requestId) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

final productsNotifierProvider =
    AsyncNotifierProvider<ProductsNotifier, ProductsState>(
      ProductsNotifier.new,
    );
