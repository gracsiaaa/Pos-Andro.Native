import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  Future<void> _confirmClearCart(BuildContext context, WidgetRef ref) async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Kosongkan Keranjang?',
      description: 'Seluruh item dalam keranjang saat ini akan dihapus.',
      icon: Icons.delete_outline_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Kosongkan',
      isDestructive: true,
    );
    if (confirmed == true) {
      ref.read(cartProvider.notifier).clear();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Keranjang Belanja'),
        actions: [
          if (!cart.isEmpty)
            IconButton(
              tooltip: 'Kosongkan Keranjang',
              onPressed: () => _confirmClearCart(context, ref),
              constraints: const BoxConstraints(
                minWidth: AppDimensions.minTouchTarget,
                minHeight: AppDimensions.minTouchTarget,
              ),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: cart.isEmpty
            ? AppEmptyState(
                icon: Icons.shopping_cart_outlined,
                title: 'Keranjang Masih Kosong',
                description: 'Pilih produk dari katalog POS untuk mulai mencatat transaksi.',
                actionLabel: 'Kembali ke Katalog',
                onAction: () => context.go(AppRoutes.pos),
              )
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: AppSpacing.screenPadding,
                    sliver: SliverList.separated(
                      itemCount: cart.items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.s12),
                      itemBuilder: (context, index) {
                        final item = cart.items[index];
                        return _CartItemCard(
                          item: item,
                          onIncrement: () {
                            final ok = ref
                                .read(cartProvider.notifier)
                                .incrementQuantity(item.product.id);
                            if (!ok) {
                              AppSnackbar.show(
                                context,
                                message:
                                    'Stok ${item.product.name} tersisa ${item.product.stock}.',
                                type: AppSnackbarType.warning,
                              );
                            }
                          },
                          onDecrement: () => ref
                              .read(cartProvider.notifier)
                              .decrementQuantity(item.product.id),
                          onRemove: () => ref
                              .read(cartProvider.notifier)
                              .removeProduct(item.product.id),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _CartTotalsFooter(
                      cart: cart,
                      onCheckout: () => context.push(AppRoutes.checkout),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final canIncrement = item.quantity < item.product.stock;

    return AppCard(
      showShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.product.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      '${CurrencyFormatter.format(item.product.sellingPrice)} • Stok ${item.product.stock}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus ${item.product.name}',
                onPressed: onRemove,
                constraints: const BoxConstraints(
                  minWidth: AppDimensions.minTouchTarget,
                  minHeight: AppDimensions.minTouchTarget,
                ),
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: AppRadius.secondaryButtonRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Kurangi',
                      onPressed: onDecrement,
                      constraints: const BoxConstraints(
                        minWidth: AppDimensions.minTouchTarget,
                        minHeight: AppDimensions.minTouchTarget,
                      ),
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8,
                      ),
                      child: Text(
                        '${item.quantity}',
                        style: AppTypography.cardTitle,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tambah',
                      onPressed: canIncrement ? onIncrement : null,
                      constraints: const BoxConstraints(
                        minWidth: AppDimensions.minTouchTarget,
                        minHeight: AppDimensions.minTouchTarget,
                      ),
                      icon: Icon(
                        Icons.add_rounded,
                        size: 18,
                        color: canIncrement
                            ? AppColors.primary
                            : AppColors.disabledForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      CurrencyFormatter.format(item.subtotal),
                      style: AppTypography.productPrice,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartTotalsFooter extends StatelessWidget {
  const _CartTotalsFooter({required this.cart, required this.onCheckout});

  final CartState cart;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SummaryRow(
            label: 'Subtotal (${cart.totalItems} item)',
            value: CurrencyFormatter.format(cart.subtotal),
          ),
          const SizedBox(height: AppSpacing.s4),
          _SummaryRow(
            label: 'Diskon',
            value: CurrencyFormatter.format(cart.discount),
          ),
          const SizedBox(height: AppSpacing.s4),
          _SummaryRow(
            label: 'Pajak',
            value: CurrencyFormatter.format(cart.tax),
          ),
          const Divider(height: AppSpacing.s20, color: AppColors.border),
          Row(
            children: [
              const Expanded(
                child: Text('Total Tagihan', style: AppTypography.cardTitle),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    CurrencyFormatter.format(cart.total),
                    style: AppTypography.sectionTitle.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          AppButton(
            label: 'Lanjut ke Pembayaran',
            leadingIcon: Icons.payments_outlined,
            onPressed: onCheckout,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTypography.bodySecondary)),
        Text(
          value,
          style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
