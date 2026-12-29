import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../cart/presentation/notifiers/cart_notifier.dart';
import '../../domain/entities/product.dart';
import '../notifiers/products_notifier.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final int productId;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _quantity = 1;
  bool _isAdding = false;

  Future<void> _addToCart(Product product) async {
    setState(() => _isAdding = true);
    try {
      await ref
          .read(cartNotifierProvider.notifier)
          .addItem(product, quantity: _quantity);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Added $_quantity x "${product.title}" to cart'),
            action: SnackBarAction(
              label: 'Cart',
              onPressed: () => context.go(AppRoutes.cart),
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureMessage(error))));
    } finally {
      if (mounted) {
        setState(() => _isAdding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productDetailProvider(widget.productId));
    final cartCount = ref.watch(cartTotalQuantityProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Details'),
        actions: [
          IconButton(
            onPressed: () => context.go(AppRoutes.cart),
            icon: Badge.count(
              count: cartCount,
              isLabelVisible: cartCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
        ],
      ),
      body: AsyncValueView<Product>(
        value: productState,
        onRetry: () => ref.invalidate(productDetailProvider(widget.productId)),
        data: (product) {
          final gallery = product.images.isNotEmpty
              ? product.images
              : [product.thumbnail];

          return Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    SizedBox(
                      height: 280,
                      child: PageView.builder(
                        itemCount: gallery.length,
                        itemBuilder: (context, index) {
                          return AppNetworkImage(
                            url: gallery[index],
                            fit: BoxFit.contain,
                            fallbackIconSize: 48,
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Chip(label: Text(product.category)),
                              if (product.brand != null &&
                                  product.brand!.isNotEmpty)
                                Chip(label: Text(product.brand!)),
                              Chip(
                                avatar: Icon(
                                  Icons.star_rounded,
                                  size: 18,
                                  color: context.appColors.ratingStar,
                                ),
                                label: Text(product.rating.toStringAsFixed(1)),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            product.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                AppFormatters.currency(product.discountedPrice),
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              if (product.discountPercentage >= 1) ...[
                                const SizedBox(width: 10),
                                Text(
                                  AppFormatters.currency(product.price),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    decoration: TextDecoration.lineThrough,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            product.stock > 0
                                ? '${product.stock} in stock'
                                : 'Out of stock',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: product.stock > 0
                                  ? context.appColors.success
                                  : theme.colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Description',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            product.description,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      top: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton.outlined(
                        onPressed: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Text(
                          '$_quantity',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton.outlined(
                        onPressed: _quantity < product.stock
                            ? () => setState(() => _quantity++)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: product.stock > 0 && !_isAdding
                              ? () => _addToCart(product)
                              : null,
                          icon: _isAdding
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.add_shopping_cart_rounded),
                          label: Text(_isAdding ? 'Adding...' : 'Add to Cart'),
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
    );
  }
}
