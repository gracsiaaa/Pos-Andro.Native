import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_bottom_sheet.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_search_field.dart';
import 'package:pos_andro/core/widgets/app_segmented_control.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_notifier.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';
import 'package:pos_andro/features/products/data/product_model.dart';
import 'package:pos_andro/features/products/presentation/inventory_providers.dart';
import 'package:pos_andro/features/stock/data/stock_movement_model.dart';

enum _StockTab { products, history }

class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key});

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  _StockTab _tab = _StockTab.products;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _invalidateAfterAdjustment() {
    ref.invalidate(productsListProvider);
    ref.invalidate(stockMovementsProvider);
    ref.invalidate(posCatalogProvider);
    ref.invalidate(dashboardProvider);
  }

  Future<void> _openAdjustSheet(ProductModel product) async {
    final adjusted = await AppBottomSheet.show<bool>(
      context,
      title: 'Penyesuaian Stok',
      builder: (_) => _StockAdjustmentSheet(product: product),
    );
    if (adjusted == true && mounted) {
      _invalidateAfterAdjustment();
      AppSnackbar.show(
        context,
        message: 'Stok "${product.name}" berhasil disesuaikan.',
        type: AppSnackbarType.success,
      );
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      helpText: 'Pilih Rentang Tanggal Mutasi',
    );
    if (picked != null && mounted) {
      ref
          .read(stockMovementsFilterProvider.notifier)
          .setDateRange(
            DateFormatter.toIsoDate(picked.start),
            DateFormatter.toIsoDate(picked.end),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.stock),
      appBar: AppBar(title: const Text('Stok & Mutasi')),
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
              child: AppSegmentedControl<_StockTab>(
                options: const [
                  AppSegmentOption(
                    value: _StockTab.products,
                    label: 'Penyesuaian Stok',
                    icon: Icons.tune_rounded,
                  ),
                  AppSegmentOption(
                    value: _StockTab.history,
                    label: 'Riwayat Mutasi',
                    icon: Icons.history_rounded,
                  ),
                ],
                selectedValue: _tab,
                onChanged: (tab) => setState(() => _tab = tab),
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: _tab == _StockTab.products
                  ? _buildProductsStockTab()
                  : _buildMovementsTab(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsStockTab() {
    final productsAsync = ref.watch(productsListProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s12,
            AppSpacing.s16,
            AppSpacing.s8,
          ),
          child: AppSearchField(
            controller: _searchController,
            hintText: 'Cari produk untuk penyesuaian stok...',
            onChanged: (v) =>
                ref.read(productsFilterProvider.notifier).setSearch(v),
            onClear: () =>
                ref.read(productsFilterProvider.notifier).setSearch(''),
          ),
        ),
        Expanded(
          child: productsAsync.when(
            loading: () =>
                const AppLoadingState(message: 'Memuat data stok produk...'),
            error: (error, _) => AppErrorState(
              message: error is AppException
                  ? error.message
                  : 'Gagal memuat data stok.',
              onRetry: () => ref.invalidate(productsListProvider),
            ),
            data: (products) {
              if (products.isEmpty) {
                return const AppEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Produk Tidak Ditemukan',
                  description:
                      'Tidak ada produk yang cocok dengan pencarian Anda.',
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async => _invalidateAfterAdjustment(),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AppSpacing.screenPadding,
                  itemCount: products.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.s12),
                  itemBuilder: (context, index) {
                    final p = products[index];
                    final (
                      String label,
                      AppBadgeVariant variant,
                    ) = p.isOutOfStock
                        ? ('Habis (0)', AppBadgeVariant.error)
                        : p.isLowStock
                        ? ('Menipis (${p.stock})', AppBadgeVariant.warning)
                        : ('Stok ${p.stock}', AppBadgeVariant.success);

                    return AppCard(
                      showShadow: true,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.cardTitle,
                                ),
                                const SizedBox(height: AppSpacing.s4),
                                Text(
                                  'SKU: ${p.sku} • Min. stok: ${p.minStock}',
                                  style: AppTypography.caption,
                                ),
                                const SizedBox(height: AppSpacing.s8),
                                AppBadge(label: label, variant: variant),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          AppButton(
                            label: 'Sesuaikan',
                            variant: AppButtonVariant.secondary,
                            isFullWidth: false,
                            onPressed: () => _openAdjustSheet(p),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMovementsTab() {
    final filter = ref.watch(stockMovementsFilterProvider);
    final movementsAsync = ref.watch(stockMovementsProvider);
    final productsAsync = ref.watch(productsListProvider);
    final products = productsAsync.value ?? const <ProductModel>[];

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s12,
            AppSpacing.s16,
            AppSpacing.s12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: filter.type == null,
                      onSelected: (_) => ref
                          .read(stockMovementsFilterProvider.notifier)
                          .setType(null),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    ChoiceChip(
                      label: const Text('Masuk'),
                      selected: filter.type == AppConstants.stockIn,
                      onSelected: (_) => ref
                          .read(stockMovementsFilterProvider.notifier)
                          .setType(AppConstants.stockIn),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    ChoiceChip(
                      label: const Text('Keluar'),
                      selected: filter.type == AppConstants.stockOut,
                      onSelected: (_) => ref
                          .read(stockMovementsFilterProvider.notifier)
                          .setType(AppConstants.stockOut),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    ChoiceChip(
                      label: const Text('Penyesuaian'),
                      selected: filter.type == AppConstants.stockAdjustment,
                      onSelected: (_) => ref
                          .read(stockMovementsFilterProvider.notifier)
                          .setType(AppConstants.stockAdjustment),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    ChoiceChip(
                      label: const Text('Retur'),
                      selected: filter.type == AppConstants.stockReturn,
                      onSelected: (_) => ref
                          .read(stockMovementsFilterProvider.notifier)
                          .setType(AppConstants.stockReturn),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: filter.productId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12,
                          vertical: AppSpacing.s8,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Semua Produk'),
                        ),
                        ...products.map(
                          (p) => DropdownMenuItem<int?>(
                            value: p.id,
                            child: Text(
                              p.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => ref
                          .read(stockMovementsFilterProvider.notifier)
                          .setProduct(v),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  OutlinedButton.icon(
                    onPressed: _pickDateRange,
                    icon: const Icon(Icons.date_range_outlined, size: 18),
                    label: Text(
                      filter.startDate == null
                          ? 'Tanggal'
                          : '${filter.startDate}',
                    ),
                  ),
                  if (filter.startDate != null) ...[
                    const SizedBox(width: AppSpacing.s4),
                    IconButton(
                      tooltip: 'Reset Tanggal',
                      onPressed: () => ref
                          .read(stockMovementsFilterProvider.notifier)
                          .setDateRange(null, null),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: movementsAsync.when(
            loading: () =>
                const AppLoadingState(message: 'Memuat riwayat mutasi stok...'),
            error: (error, _) => AppErrorState(
              message: error is AppException
                  ? error.message
                  : 'Gagal memuat riwayat mutasi stok.',
              onRetry: () => ref.invalidate(stockMovementsProvider),
            ),
            data: (movements) {
              if (movements.isEmpty) {
                return const AppEmptyState(
                  icon: Icons.swap_vert_rounded,
                  title: 'Belum Ada Mutasi Stok',
                  description: 'Riwayat perubahan stok dari penjualan, retur, dan penyesuaian akan muncul di sini.',
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async => ref.invalidate(stockMovementsProvider),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AppSpacing.screenPadding,
                  itemCount: movements.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.s12),
                  itemBuilder: (context, index) =>
                      _MovementCard(movement: movements[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.movement});

  final StockMovementModel movement;

  @override
  Widget build(BuildContext context) {
    final (String typeLabel, AppBadgeVariant variant) = switch (movement.type) {
      AppConstants.stockIn => ('Masuk', AppBadgeVariant.success),
      AppConstants.stockOut => ('Keluar', AppBadgeVariant.error),
      AppConstants.stockAdjustment => ('Penyesuaian', AppBadgeVariant.warning),
      AppConstants.stockReturn => ('Retur', AppBadgeVariant.information),
      _ => (movement.type, AppBadgeVariant.neutral),
    };

    final isIncrease = movement.stockAfter >= movement.stockBefore;
    final deltaText = isIncrease
        ? '+${movement.quantity}'
        : '-${movement.quantity}';

    return AppCard(
      showShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppBadge(label: typeLabel, variant: variant),
              const Spacer(),
              Text(
                '$deltaText (${movement.stockBefore} → ${movement.stockAfter})',
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isIncrease ? AppColors.success : AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            movement.productName ?? 'Produk #${movement.productId}',
            style: AppTypography.cardTitle,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            '${movement.userName ?? 'Sistem'} • ${DateFormatter.formatIsoDateTime(movement.createdAt)}',
            style: AppTypography.caption,
          ),
          if (movement.note != null && movement.note!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s4),
            Text(movement.note!, style: AppTypography.bodySecondary),
          ],
        ],
      ),
    );
  }
}

class _StockAdjustmentSheet extends ConsumerStatefulWidget {
  const _StockAdjustmentSheet({required this.product});

  final ProductModel product;

  @override
  ConsumerState<_StockAdjustmentSheet> createState() =>
      _StockAdjustmentSheetState();
}

class _StockAdjustmentSheetState extends ConsumerState<_StockAdjustmentSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _newStockController;
  final TextEditingController _noteController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _newStockController = TextEditingController(
      text: '${widget.product.stock}',
    );
  }

  @override
  void dispose() {
    _newStockController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    final newStock = int.parse(_newStockController.text.trim());
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await ref
          .read(stockServiceProvider)
          .adjustStock(
            user,
            productId: widget.product.id,
            newStock: newStock,
            note: _noteController.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = 'Gagal menyimpan penyesuaian stok.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsedTarget = int.tryParse(_newStockController.text.trim());
    final currentStock = widget.product.stock;
    final delta = parsedTarget != null ? parsedTarget - currentStock : null;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.product.name, style: AppTypography.cardTitle),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Stok Saat Ini: $currentStock unit',
            style: AppTypography.bodySecondary,
          ),
          const SizedBox(height: AppSpacing.s12),
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: AppColors.errorSoft,
                borderRadius: AppRadius.secondaryButtonRadius,
              ),
              child: Text(
                _errorMessage!,
                style: AppTypography.body.copyWith(color: AppColors.error),
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          AppTextField(
            label: 'Target Stok Baru',
            controller: _newStockController,
            keyboardType: TextInputType.number,
            enabled: !_isSaving,
            onChanged: (_) => setState(() {}),
            validator: (v) {
              final parsed = int.tryParse((v ?? '').trim());
              if (parsed == null || parsed < 0) {
                return 'Stok baru harus berupa bilangan bulat >= 0.';
              }
              if (parsed == currentStock) {
                return 'Stok baru harus berbeda dari stok saat ini.';
              }
              return null;
            },
          ),
          if (delta != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: delta > 0
                    ? AppColors.successSoft
                    : delta < 0
                    ? AppColors.warningSoft
                    : AppColors.neutralSoft,
                borderRadius: AppRadius.secondaryButtonRadius,
              ),
              child: Text(
                delta > 0
                    ? 'Selisih: +$delta (dicatat sebagai Stok Masuk)'
                    : delta < 0
                    ? 'Selisih: $delta (dicatat sebagai Penyesuaian)'
                    : 'Tidak ada perubahan stok.',
                style: AppTypography.caption.copyWith(
                  color: delta > 0
                      ? AppColors.success
                      : delta < 0
                      ? AppColors.warning
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Catatan / Alasan Penyesuaian',
            hintText: 'Contoh: Hasil stok opname gudang',
            controller: _noteController,
            enabled: !_isSaving,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.s16),
          AppButton(
            label: 'Simpan Penyesuaian',
            isLoading: _isSaving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
