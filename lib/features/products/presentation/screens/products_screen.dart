import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../cart/presentation/providers/cart_controller.dart';
import '../../domain/entities/product.dart';
import '../providers/products_controller.dart';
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
      ref.read(productsControllerProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(productsFilterProvider.notifier).setQuery(value);
    });
  }

  Future<void> _addToCart(Product product) async {
    try {
      await ref.read(cartControllerProvider.notifier).addItem(product);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Added "${product.title}" to cart'),
            action: SnackBarAction(
              label: 'View Cart',
              onPressed: () => context.push(AppRoutes.cart),
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(productsControllerProvider);
    final categoriesState = ref.watch(productCategoriesProvider);
    final filter = ref.watch(productsFilterProvider);
    final cartCount = ref.watch(cartTotalQuantityProvider);
    final user = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop'),
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.cart),
            tooltip: 'Cart',
            icon: Badge.count(
              count: cartCount,
              isLabelVisible: cartCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          IconButton(
            onPressed: () => context.push(AppRoutes.profile),
            tooltip: 'Account',
            icon: CircleAvatar(
              radius: 14,
              backgroundImage: (user != null && user.image.isNotEmpty)
                  ? NetworkImage(user.image)
                  : null,
              child: (user == null || user.image.isEmpty)
                  ? const Icon(Icons.person_outline, size: 18)
                  : null,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search products...',
              leading: const Icon(Icons.search_rounded),
              trailing: [
                if (filter.query.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _searchController.clear();
                      ref.read(productsFilterProvider.notifier).setQuery('');
                    },
                  ),
              ],
              onChanged: _onSearchChanged,
            ),
          ),
          categoriesState.when(
            data: (categories) => SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ChoiceChip(
                      label: const Text('All'),
                      selected: filter.category == null,
                      onSelected: (_) {
                        ref
                            .read(productsFilterProvider.notifier)
                            .selectCategory(null);
                      },
                    );
                  }
                  final category = categories[index - 1];
                  return ChoiceChip(
                    label: Text(category.name),
                    selected: filter.category == category.slug,
                    onSelected: (_) {
                      _searchController.clear();
                      ref
                          .read(productsFilterProvider.notifier)
                          .selectCategory(category.slug);
                    },
                  );
                },
              ),
            ),
            loading: () => const SizedBox(height: 44),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: AsyncValueView<ProductsState>(
              value: productsState,
              onRetry: () =>
                  ref.read(productsControllerProvider.notifier).refresh(),
              data: (state) {
                if (state.products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.search_off_rounded, size: 48),
                        const SizedBox(height: 12),
                        const Text('No products match your filter.'),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () {
                            _searchController.clear();
                            ref.read(productsFilterProvider.notifier).clear();
                          },
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(productsControllerProvider.notifier).refresh(),
                  child: CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.all(16),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.68,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final product = state.products[index];
                              return ProductCard(
                                product: product,
                                onTap: () => context
                                    .push(AppRoutes.productDetail(product.id)),
                                onAddToCart: () => _addToCart(product),
                              );
                            },
                            childCount: state.products.length,
                          ),
                        ),
                      ),
                      if (state.isLoadingMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
