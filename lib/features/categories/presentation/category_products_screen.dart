import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_search_field.dart';
import 'package:pos_andro/features/categories/data/category_model.dart';
import 'package:pos_andro/features/products/data/product_model.dart';
import 'package:pos_andro/features/products/presentation/inventory_providers.dart';

class CategoryProductsScreen extends ConsumerStatefulWidget {
  const CategoryProductsScreen({super.key, required this.category});

  final CategoryModel category;

  @override
  ConsumerState<CategoryProductsScreen> createState() =>
      _CategoryProductsScreenState();
}

class _CategoryProductsScreenState
    extends ConsumerState<CategoryProductsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final provider = categoryProductsProvider(widget.category.id);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(widget.category.name)),
      body: SafeArea(
        child: ref.watch(provider).when(
          loading: () => const AppLoadingState(message: 'Memuat produk...'),
          error: (error, _) => SingleChildScrollView(
            child: AppErrorState(
              message: error is AppException
                  ? error.message
                  : 'Gagal memuat produk kategori ini.',
              onRetry: () => ref.invalidate(provider),
            ),
          ),
          data: (products) {
            if (products.isEmpty) {
              return const SingleChildScrollView(
                child: AppEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Belum ada produk',
                  description: 'Pilih kategori ini saat menambahkan produk.',
                ),
              );
            }

            final results = _query.isEmpty
                ? products
                : products.where((product) {
                    return product.name.toLowerCase().contains(_query) ||
                        product.sku.toLowerCase().contains(_query) ||
                        (product.barcode?.toLowerCase().contains(_query) ??
                            false);
                  }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: AppSearchField(
                    hintText: 'Nama, SKU, atau barcode',
                    onChanged: (value) => setState(() {
                      _query = value.trim().toLowerCase();
                    }),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    key: ValueKey(_query),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s8,
                    ),
                    itemCount: results.length + 1,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.s12),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Text(
                          results.isEmpty
                              ? 'Produk tidak ditemukan di kategori ini.'
                              : '${results.length} dari ${products.length} produk',
                          style: AppTypography.bodySecondary,
                        );
                      }
                      return _ProductCard(product: results[index - 1]);
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(product.name, style: AppTypography.cardTitle),
          Text('SKU: ${product.sku}', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.s8),
          Text(
            CurrencyFormatter.format(product.sellingPrice),
            style: AppTypography.cardTitle.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s4,
            children: [
              AppBadge(
                label: product.isActive ? 'Aktif' : 'Nonaktif',
                variant: product.isActive
                    ? AppBadgeVariant.success
                    : AppBadgeVariant.neutral,
              ),
              AppBadge(
                label: product.isOutOfStock
                    ? 'Stok habis'
                    : 'Stok: ${product.stock}',
                variant: product.isOutOfStock
                    ? AppBadgeVariant.error
                    : AppBadgeVariant.information,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
