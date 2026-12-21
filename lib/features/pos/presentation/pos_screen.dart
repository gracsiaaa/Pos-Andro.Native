import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_search_field.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';
import 'package:pos_andro/features/products/data/product_model.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await AppDialog.show(
      context,
      title: 'Keluar dari Sesi?',
      description: 'Anda akan keluar dari akun aktif dan keranjang belanja akan dikosongkan.',
      icon: Icons.logout_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (confirmed == true) {
      await ref.read(authStateProvider.notifier).logout();
    }
  }

  Future<void> _handleSearchSubmitted(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    try {
      final match = await ref
          .read(productServiceProvider)
          .findExactPosMatch(user, trimmed);
      if (!mounted) return;

      if (match != null) {
        final result = ref.read(cartProvider.notifier).addProduct(match);
        if (result == CartAddResult.added) {
          _searchController.clear();
          ref.read(posFilterProvider.notifier).setSearch('');
          AppSnackbar.show(
            context,
            message: '${match.name} ditambahkan ke keranjang.',
            type: AppSnackbarType.success,
          );
        } else {
          AppSnackbar.show(
            context,
            message:
                'Stok ${match.name} di keranjang sudah mencapai batas (${match.stock}).',
            type: AppSnackbarType.warning,
          );
        }
      } else {
        final currentCatalog = ref.read(posCatalogProvider).value ?? [];
        if (currentCatalog.isEmpty) {
          AppSnackbar.show(
            context,
            message: 'Produk "$trimmed" tidak ditemukan atau stok habis.',
            type: AppSnackbarType.information,
          );
        }
      }
    } on AppException catch (e) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: e.message,
        type: AppSnackbarType.error,
      );
    }
  }

  void _addProductToCart(PosProductItem item) {
    final result = ref.read(cartProvider.notifier).addProduct(item);
    if (result == CartAddResult.stockLimitReached) {
      AppSnackbar.show(
        context,
        message:
            'Stok ${item.name} di keranjang sudah maksimal (${item.stock}).',
        type: AppSnackbarType.warning,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    if (user == null) {
      return const SizedBox.shrink();
    }

    final filter = ref.watch(posFilterProvider);
    final categoriesAsync = ref.watch(posCategoriesProvider);
    final catalogAsync = ref.watch(posCatalogProvider);
    final cart = ref.watch(cartProvider);
    final canAccessDashboard = AuthorizationService.canAccessDashboard(user);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.pos),
      appBar: AppBar(
        title: const Text('Kasir POS'),
        actions: [
          _CartAppBarButton(
            count: cart.totalItems,
            onPressed: () => context.push(AppRoutes.cart),
          ),
          if (canAccessDashboard)
            IconButton(
              tooltip: 'Buka Dashboard',
              onPressed: () => context.go(AppRoutes.dashboard),
              constraints: const BoxConstraints(
                minWidth: AppDimensions.minTouchTarget,
                minHeight: AppDimensions.minTouchTarget,
              ),
              icon: const Icon(Icons.dashboard_outlined),
            ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _confirmLogout,
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s8,
                AppSpacing.s16,
                AppSpacing.s12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSearchField(
                    controller: _searchController,
                    hintText: 'Cari nama, SKU, atau scan barcode...',
                    onChanged: (value) =>
                        ref.read(posFilterProvider.notifier).setSearch(value),
                    onSubmitted: _handleSearchSubmitted,
                    onClear: () =>
                        ref.read(posFilterProvider.notifier).setSearch(''),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  categoriesAsync.when(
                    loading: () => const SizedBox(height: 36),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (categories) {
                      return SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: AppSpacing.s8),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              final selected = filter.categoryId == null;
                              return ChoiceChip(
                                label: const Text('Semua'),
                                selected: selected,
                                onSelected: (_) => ref
                                    .read(posFilterProvider.notifier)
                                    .setCategory(null),
                              );
                            }
                            final cat = categories[index - 1];
                            final selected = filter.categoryId == cat.id;
                            return ChoiceChip(
                              label: Text(cat.name),
                              selected: selected,
                              onSelected: (_) => ref
                                  .read(posFilterProvider.notifier)
                                  .setCategory(cat.id),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: catalogAsync.when(
                loading: () =>
                    const AppLoadingState(message: 'Memuat katalog POS...'),
                error: (error, _) {
                  final msg = error is AppException
                      ? error.message
                      : 'Gagal memuat katalog produk.';
                  return AppErrorState(
                    message: msg,
                    onRetry: () => ref.invalidate(posCatalogProvider),
                  );
                },
                data: (items) {
                  if (items.isEmpty) {
                    final hasFilter =
                        filter.search.trim().isNotEmpty ||
                        filter.categoryId != null;
                    return AppEmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: hasFilter
                          ? 'Produk Tidak Ditemukan'
                          : 'Katalog POS Kosong',
                      description: hasFilter
                          ? 'Tidak ada produk aktif dengan stok tersedia untuk filter saat ini.'
                          : 'Belum ada produk aktif dengan stok lebih dari 0.',
                      actionLabel: hasFilter ? 'Reset Filter' : null,
                      onAction: hasFilter
                          ? () {
                              _searchController.clear();
                              ref.read(posFilterProvider.notifier).reset();
                            }
                          : null,
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      ref.invalidate(posCategoriesProvider);
                      ref.invalidate(posCatalogProvider);
                    },
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s16,
                        AppSpacing.s12,
                        AppSpacing.s16,
                        AppSpacing.s24,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.s12),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final qtyInCart = cart.quantityOf(item.id);
                        return _PosCatalogCard(
                          item: item,
                          qtyInCart: qtyInCart,
                          onAdd: () => _addProductToCart(item),
                          onIncrement: () {
                            final ok = ref
                                .read(cartProvider.notifier)
                                .incrementQuantity(item.id);
                            if (!ok) {
                              AppSnackbar.show(
                                context,
                                message:
                                    'Stok ${item.name} hanya tersisa ${item.stock}.',
                                type: AppSnackbarType.warning,
                              );
                            }
                          },
                          onDecrement: () => ref
                              .read(cartProvider.notifier)
                              .decrementQuantity(item.id),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : _BottomCartSummaryBar(
              itemCount: cart.totalItems,
              subtotal: cart.subtotal,
              onOpenCart: () => context.push(AppRoutes.cart),
            ),
    );
  }
}

class _CartAppBarButton extends StatelessWidget {
  const _CartAppBarButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        IconButton(
          tooltip: 'Keranjang',
          onPressed: onPressed,
          constraints: const BoxConstraints(
            minWidth: AppDimensions.minTouchTarget,
            minHeight: AppDimensions.minTouchTarget,
          ),
          icon: const Icon(Icons.shopping_cart_outlined),
        ),
        if (count > 0)
          Positioned(
            top: 6,
            right: 6,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.pillRadius,
                ),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                alignment: Alignment.center,
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: const TextStyle(
                    color: AppColors.onPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PosCatalogCard extends StatelessWidget {
  const _PosCatalogCard({
    required this.item,
    required this.qtyInCart,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
  });

  final PosProductItem item;
  final int qtyInCart;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final isLowStock = item.stock <= item.minStock;

    return AppCard(
      showShadow: true,
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.categoryName ?? 'Produk',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              AppBadge(
                label: isLowStock
                    ? 'Menipis (${item.stock})'
                    : 'Stok ${item.stock}',
                variant: isLowStock
                    ? AppBadgeVariant.warning
                    : AppBadgeVariant.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            item.name,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.cardTitle,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            item.barcode == null
                ? 'SKU: ${item.sku}'
                : 'SKU: ${item.sku} • ${item.barcode}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption,
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    CurrencyFormatter.format(item.sellingPrice),
                    style: AppTypography.productPrice.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              if (qtyInCart == 0)
                SizedBox(
                  height: AppDimensions.minTouchTarget,
                  child: ElevatedButton.icon(
                    onPressed: onAdd,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primarySoft,
                      foregroundColor: AppColors.primary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.secondaryButtonRadius,
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: AppRadius.secondaryButtonRadius,
                    border: Border.all(color: AppColors.primary.withAlpha(60)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Kurangi ${item.name}',
                        onPressed: onDecrement,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: AppDimensions.minTouchTarget,
                        ),
                        icon: const Icon(
                          Icons.remove_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s4,
                        ),
                        child: Text(
                          '$qtyInCart',
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tambah ${item.name}',
                        onPressed: qtyInCart < item.stock ? onIncrement : null,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: AppDimensions.minTouchTarget,
                        ),
                        icon: Icon(
                          Icons.add_rounded,
                          size: 18,
                          color: qtyInCart < item.stock
                              ? AppColors.primary
                              : AppColors.disabledForeground,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomCartSummaryBar extends StatelessWidget {
  const _BottomCartSummaryBar({
    required this.itemCount,
    required this.subtotal,
    required this.onOpenCart,
  });

  final int itemCount;
  final int subtotal;
  final VoidCallback onOpenCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s12,
            AppSpacing.s16,
            AppSpacing.s12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$itemCount item di keranjang',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.format(subtotal),
                        style: AppTypography.sectionTitle.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              AppButton(
                label: 'Keranjang',
                leadingIcon: Icons.shopping_cart_checkout_rounded,
                isFullWidth: false,
                onPressed: onOpenCart,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
