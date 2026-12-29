import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../domain/entities/cart.dart';
import '../notifiers/cart_notifier.dart';
import '../widgets/cart_item_tile.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  Future<void> _runCartAction(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureMessage(error))));
    }
  }

  Future<void> _checkout(BuildContext context, WidgetRef ref, Cart cart) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Order'),
        content: Text(
          'Place order for ${cart.totalQuantity} item(s) totaling '
          '${AppFormatters.currency(cart.discountedTotal)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Place Order'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      final receipt = await ref.read(cartNotifierProvider.notifier).checkout();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Order ${receipt.orderId} placed (${AppFormatters.currency(receipt.finalTotal)})!',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(failureMessage(error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartNotifierProvider);
    final theme = Theme.of(context);
    Future<void> refresh() => _runCartAction(
      context,
      () => ref.read(cartNotifierProvider.notifier).refresh(),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Cart'),
        actions: [
          if (cartState.value != null && !cartState.value!.isEmpty)
            TextButton(
              onPressed: () => _runCartAction(
                context,
                () => ref.read(cartNotifierProvider.notifier).clearCart(),
              ),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: AsyncValueView<Cart>(
        value: cartState,
        onRetry: () => ref.invalidate(cartNotifierProvider),
        data: (cart) {
          if (cart.isEmpty) {
            return RefreshIndicator(
              onRefresh: refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              AppAssets.emptyCart,
                              width: 96,
                              height: 96,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'Your cart is empty',
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Add products from the shop to see them here.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            FilledButton(
                              onPressed: () => context.go(AppRoutes.products),
                              child: const Text('Browse Products'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final savings = (cart.total - cart.discountedTotal).clamp(
            0,
            cart.total,
          );

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: refresh,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final item = cart.items[index];
                      final notifier = ref.read(cartNotifierProvider.notifier);
                      return CartItemTile(
                        item: item,
                        onIncrement: () => _runCartAction(
                          context,
                          () => notifier.changeQuantity(item.productId, 1),
                        ),
                        onDecrement: () => _runCartAction(
                          context,
                          () => notifier.changeQuantity(item.productId, -1),
                        ),
                        onRemove: () => _runCartAction(
                          context,
                          () => notifier.removeItem(item.productId),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      top: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Subtotal (${cart.totalQuantity} items)',
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(AppFormatters.currency(cart.total)),
                        ],
                      ),
                      if (savings > 0.01) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Discount',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: context.appColors.success,
                              ),
                            ),
                            Text(
                              '-${AppFormatters.currency(savings)}',
                              style: TextStyle(
                                color: context.appColors.success,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            AppFormatters.currency(cart.discountedTotal),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => _checkout(context, ref, cart),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Checkout'),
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
