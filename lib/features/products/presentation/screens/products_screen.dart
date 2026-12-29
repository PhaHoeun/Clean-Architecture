import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../cart/presentation/notifiers/cart_notifier.dart';
import '../../domain/entities/product.dart';
import '../notifiers/products_notifier.dart';
import '../widgets/product_card.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 250) {
      ref.read(productsNotifierProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(productsNotifierProvider.notifier).setQuery(value);
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    ref.read(productsNotifierProvider.notifier).setQuery('');
  }

  void _selectCategory(String? slug) {
    _searchDebounce?.cancel();
    if (slug != null) {
      _searchController.clear();
    }
    ref.read(productsNotifierProvider.notifier).selectCategory(slug);
  }

  void _resetFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    ref.read(productsNotifierProvider.notifier).clearFilters();
  }

  Future<void> _addToCart(Product product) async {
    try {
      await ref.read(cartNotifierProvider.notifier).addItem(product);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Added "${product.title}" to cart'),
            action: SnackBarAction(
              label: 'View Cart',
              onPressed: () => context.go(AppRoutes.cart),
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureMessage(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(productsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Clean Shop')),
      body: Column(
        children: [
          _ProductSearchBar(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onClear: _clearSearch,
          ),
          _CategoryFilterBar(onSelected: _selectCategory),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: AsyncValueView<ProductsState>(
              value: productsState,
              onRetry: () =>
                  ref.read(productsNotifierProvider.notifier).refresh(),
              data: (state) {
                if (state.products.isEmpty && !state.isFiltering) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.search_off_rounded, size: 48),
                        const SizedBox(height: AppSpacing.md),
                        const Text('No products match your filter.'),
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: _resetFilters,
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    if (state.isFiltering) const LinearProgressIndicator(),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () => ref
                            .read(productsNotifierProvider.notifier)
                            .refresh(),
                        child: CustomScrollView(
                          controller: _scrollController,
                          slivers: [
                            SliverPadding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              sliver: SliverGrid(
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 220,
                                      mainAxisSpacing: AppSpacing.md,
                                      crossAxisSpacing: AppSpacing.md,
                                      childAspectRatio: 0.68,
                                    ),
                                delegate: SliverChildBuilderDelegate((
                                  context,
                                  index,
                                ) {
                                  final product = state.products[index];
                                  return ProductCard(
                                    product: product,
                                    onTap: () => context.push(
                                      AppRoutes.productDetail(product.id),
                                    ),
                                    onAddToCart: () => _addToCart(product),
                                  );
                                }, childCount: state.products.length),
                              ),
                            ),
                            if (state.isLoadingMore)
                              const SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: AppSpacing.lg,
                                  ),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductSearchBar extends ConsumerWidget {
  const _ProductSearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasQuery = ref.watch(
      productsNotifierProvider.select(
        (state) => state.value?.query.isNotEmpty ?? false,
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: SearchBar(
        controller: controller,
        hintText: 'Search products...',
        leading: const Icon(Icons.search_rounded),
        trailing: [
          if (hasQuery)
            IconButton(
              icon: const Icon(Icons.clear_rounded),
              onPressed: onClear,
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class _CategoryFilterBar extends ConsumerWidget {
  const _CategoryFilterBar({required this.onSelected});

  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesState = ref.watch(productCategoriesProvider);
    final selectedCategory = ref.watch(
      productsNotifierProvider.select((state) => state.value?.category),
    );

    return categoriesState.when(
      data: (categories) => SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          itemCount: categories.length + 1,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
          itemBuilder: (context, index) {
            if (index == 0) {
              return ChoiceChip(
                label: const Text('All'),
                selected: selectedCategory == null,
                onSelected: (_) => onSelected(null),
              );
            }
            final category = categories[index - 1];
            return ChoiceChip(
              label: Text(category.name),
              selected: selectedCategory == category.slug,
              onSelected: (_) => onSelected(category.slug),
            );
          },
        ),
      ),
      loading: () => const SizedBox(height: 44),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}
