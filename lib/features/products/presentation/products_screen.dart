import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:pos_andro/core/widgets/app_bottom_sheet.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_search_field.dart';
import 'package:pos_andro/core/widgets/app_segmented_control.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/categories/data/category_model.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_notifier.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';
import 'package:pos_andro/features/products/data/product_model.dart';
import 'package:pos_andro/features/products/presentation/inventory_providers.dart';
import 'package:pos_andro/features/suppliers/data/supplier_model.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _invalidateAfterMutation() {
    ref.invalidate(productsListProvider);
    ref.invalidate(categoriesListProvider);
    ref.invalidate(suppliersListProvider);
    ref.invalidate(posCatalogProvider);
    ref.invalidate(stockMovementsProvider);
    ref.invalidate(dashboardProvider);
  }

  Future<void> _openForm({ProductModel? product}) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    List<CategoryModel> categories;
    List<SupplierModel> suppliers;
    try {
      categories = await ref.read(productServiceProvider).listCategories(user);
      suppliers = await ref.read(productServiceProvider).listSuppliers(user);
    } on AppException catch (e) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: e.message,
        type: AppSnackbarType.error,
      );
      return;
    }

    if (!mounted) return;
    if (categories.isEmpty) {
      AppSnackbar.show(
        context,
        message: 'Buat minimal satu kategori terlebih dahulu.',
        type: AppSnackbarType.warning,
      );
      return;
    }

    final saved = await AppBottomSheet.show<bool>(
      context,
      title: product == null ? 'Tambah Produk' : 'Ubah Produk',
      builder: (_) => _ProductFormSheet(
        product: product,
        categories: categories,
        suppliers: suppliers,
      ),
    );

    if (saved == true && mounted) {
      _invalidateAfterMutation();
      AppSnackbar.show(
        context,
        message: product == null
            ? 'Produk baru berhasil ditambahkan.'
            : 'Perubahan produk berhasil disimpan.',
        type: AppSnackbarType.success,
      );
    }
  }

  Future<void> _confirmDeleteOrDeactivate(ProductModel product) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    final confirmed = await AppDialog.show(
      context,
      title: 'Hapus / Nonaktifkan Produk?',
      description:
          'Produk "${product.name}" akan dihapus permanen jika belum pernah terjual, atau dinonaktifkan jika sudah memiliki riwayat transaksi.',
      icon: Icons.delete_outline_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Lanjutkan',
      isDestructive: true,
    );
    if (confirmed != true) return;

    try {
      final permanentlyDeleted = await ref
          .read(productServiceProvider)
          .deleteOrDeactivateProduct(user, product.id);
      if (!mounted) return;
      _invalidateAfterMutation();
      AppSnackbar.show(
        context,
        message: permanentlyDeleted
            ? 'Produk "${product.name}" dihapus permanen.'
            : 'Produk "${product.name}" memiliki riwayat transaksi sehingga dinonaktifkan.',
        type: permanentlyDeleted
            ? AppSnackbarType.success
            : AppSnackbarType.information,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: e.message,
        type: AppSnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(productsFilterProvider);
    final categoriesAsync = ref.watch(categoriesListProvider);
    final productsAsync = ref.watch(productsListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.products),
      appBar: AppBar(
        title: const Text('Manajemen Produk'),
        actions: [
          IconButton(
            tooltip: 'Tambah Produk',
            onPressed: () => _openForm(),
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Produk'),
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
                    hintText: 'Cari nama, SKU, atau barcode...',
                    onChanged: (v) =>
                        ref.read(productsFilterProvider.notifier).setSearch(v),
                    onClear: () =>
                        ref.read(productsFilterProvider.notifier).setSearch(''),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  AppSegmentedControl<ProductStatusFilter>(
                    options: const [
                      AppSegmentOption(
                        value: ProductStatusFilter.all,
                        label: 'Semua',
                      ),
                      AppSegmentOption(
                        value: ProductStatusFilter.active,
                        label: 'Aktif',
                      ),
                      AppSegmentOption(
                        value: ProductStatusFilter.inactive,
                        label: 'Nonaktif',
                      ),
                    ],
                    selectedValue: filter.status,
                    onChanged: (s) =>
                        ref.read(productsFilterProvider.notifier).setStatus(s),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  categoriesAsync.when(
                    loading: () => const SizedBox(height: 36),
                    error: (_, _) => const SizedBox.shrink(),
                    data: (categories) => SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length + 1,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: AppSpacing.s8),
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return ChoiceChip(
                              label: const Text('Semua Kategori'),
                              selected: filter.categoryId == null,
                              onSelected: (_) => ref
                                  .read(productsFilterProvider.notifier)
                                  .setCategory(null),
                            );
                          }
                          final cat = categories[index - 1];
                          return ChoiceChip(
                            label: Text(cat.name),
                            selected: filter.categoryId == cat.id,
                            onSelected: (_) => ref
                                .read(productsFilterProvider.notifier)
                                .setCategory(cat.id),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: productsAsync.when(
                loading: () =>
                    const AppLoadingState(message: 'Memuat daftar produk...'),
                error: (error, _) {
                  final msg = error is AppException
                      ? error.message
                      : 'Gagal memuat produk.';
                  return AppErrorState(
                    message: msg,
                    onRetry: () => ref.invalidate(productsListProvider),
                  );
                },
                data: (products) {
                  if (products.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'Belum Ada Produk',
                      description: 'Tambahkan produk baru atau ubah filter pencarian Anda.',
                      actionLabel: 'Tambah Produk',
                      onAction: () => _openForm(),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async => _invalidateAfterMutation(),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s16,
                        AppSpacing.s12,
                        AppSpacing.s16,
                        88,
                      ),
                      itemCount: products.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.s12),
                      itemBuilder: (context, index) {
                        final p = products[index];
                        return _ProductManagementCard(
                          product: p,
                          onEdit: () => _openForm(product: p),
                          onDelete: () => _confirmDeleteOrDeactivate(p),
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
    );
  }
}

class _ProductManagementCard extends StatelessWidget {
  const _ProductManagementCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final (String statusLabel, AppBadgeVariant variant) = !product.isActive
        ? ('Nonaktif', AppBadgeVariant.neutral)
        : product.isOutOfStock
        ? ('Stok Habis', AppBadgeVariant.error)
        : product.isLowStock
        ? ('Menipis (${product.stock})', AppBadgeVariant.warning)
        : ('Stok ${product.stock}', AppBadgeVariant.success);

    return AppCard(
      showShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  product.categoryName ?? 'Tanpa Kategori',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              AppBadge(label: statusLabel, variant: variant),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            product.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.cardTitle,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            [
              'SKU: ${product.sku}',
              if (product.barcode != null) 'Barcode: ${product.barcode}',
              if (product.supplierName != null) product.supplierName!,
            ].join(' • '),
            style: AppTypography.caption,
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Harga Beli', style: AppTypography.caption),
                    Text(
                      CurrencyFormatter.format(product.purchasePrice),
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Harga Jual', style: AppTypography.caption),
                    Text(
                      CurrencyFormatter.format(product.sellingPrice),
                      style: AppTypography.body.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ubah ${product.name}',
                onPressed: onEdit,
                constraints: const BoxConstraints(
                  minWidth: AppDimensions.minTouchTarget,
                  minHeight: AppDimensions.minTouchTarget,
                ),
                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              ),
              IconButton(
                tooltip: 'Hapus ${product.name}',
                onPressed: onDelete,
                constraints: const BoxConstraints(
                  minWidth: AppDimensions.minTouchTarget,
                  minHeight: AppDimensions.minTouchTarget,
                ),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductFormSheet extends ConsumerStatefulWidget {
  const _ProductFormSheet({
    this.product,
    required this.categories,
    required this.suppliers,
  });

  final ProductModel? product;
  final List<CategoryModel> categories;
  final List<SupplierModel> suppliers;

  @override
  ConsumerState<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _purchaseController;
  late final TextEditingController _sellingController;
  late final TextEditingController _stockController;
  late final TextEditingController _minStockController;
  late final TextEditingController _descController;

  late int _selectedCategoryId;
  int? _selectedSupplierId;
  late bool _isActive;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _skuController = TextEditingController(text: p?.sku ?? '');
    _barcodeController = TextEditingController(text: p?.barcode ?? '');
    _purchaseController = TextEditingController(
      text: p != null ? '${p.purchasePrice}' : '',
    );
    _sellingController = TextEditingController(
      text: p != null ? '${p.sellingPrice}' : '',
    );
    _stockController = TextEditingController(
      text: p != null ? '${p.stock}' : '0',
    );
    _minStockController = TextEditingController(
      text: p != null ? '${p.minStock}' : '5',
    );
    _descController = TextEditingController(text: p?.description ?? '');

    _selectedCategoryId = p?.categoryId ?? widget.categories.first.id;
    _selectedSupplierId = p?.supplierId;
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _barcodeController.dispose();
    _purchaseController.dispose();
    _sellingController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _descController.dispose();
    super.dispose();
  }

  String? _validateInt(String? value, String label) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '$label wajib diisi.';
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return '$label harus berupa bilangan bulat >= 0.';
    }
    return null;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final service = ref.read(productServiceProvider);
      if (_isEditing) {
        await service.updateProduct(
          user,
          productId: widget.product!.id,
          categoryId: _selectedCategoryId,
          supplierId: _selectedSupplierId,
          sku: _skuController.text,
          barcode: _barcodeController.text,
          name: _nameController.text,
          description: _descController.text,
          purchasePrice: int.parse(_purchaseController.text.trim()),
          sellingPrice: int.parse(_sellingController.text.trim()),
          minStock: int.parse(_minStockController.text.trim()),
          isActive: _isActive,
        );
      } else {
        await service.createProduct(
          user,
          categoryId: _selectedCategoryId,
          supplierId: _selectedSupplierId,
          sku: _skuController.text,
          barcode: _barcodeController.text,
          name: _nameController.text,
          description: _descController.text,
          purchasePrice: int.parse(_purchaseController.text.trim()),
          sellingPrice: int.parse(_sellingController.text.trim()),
          stock: int.parse(_stockController.text.trim()),
          minStock: int.parse(_minStockController.text.trim()),
          isActive: _isActive,
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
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
          _errorMessage = 'Gagal menyimpan data produk.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
            label: 'Nama Produk',
            hintText: 'Contoh: Kopi Arabika 250gr',
            controller: _nameController,
            enabled: !_isSaving,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Nama produk wajib diisi.'
                : null,
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'SKU',
            hintText: 'Contoh: KOP-001',
            controller: _skuController,
            enabled: !_isSaving,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'SKU wajib diisi.' : null,
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Barcode (Opsional)',
            hintText: 'Contoh: 8991234560001',
            controller: _barcodeController,
            enabled: !_isSaving,
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            'Kategori',
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.s8),
          DropdownButtonFormField<int>(
            initialValue: _selectedCategoryId,
            decoration: const InputDecoration(),
            items: widget.categories
                .map(
                  (c) => DropdownMenuItem<int>(
                    value: c.id,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: _isSaving
                ? null
                : (v) {
                    if (v != null) setState(() => _selectedCategoryId = v);
                  },
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            'Supplier (Opsional)',
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.s8),
          DropdownButtonFormField<int?>(
            initialValue: _selectedSupplierId,
            decoration: const InputDecoration(),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Tanpa Supplier'),
              ),
              ...widget.suppliers.map(
                (s) => DropdownMenuItem<int?>(
                  value: s.id,
                  child: Text(s.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: _isSaving
                ? null
                : (v) => setState(() => _selectedSupplierId = v),
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Harga Beli (Rp)',
                  controller: _purchaseController,
                  keyboardType: TextInputType.number,
                  enabled: !_isSaving,
                  validator: (v) => _validateInt(v, 'Harga beli'),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: AppTextField(
                  label: 'Harga Jual (Rp)',
                  controller: _sellingController,
                  keyboardType: TextInputType.number,
                  enabled: !_isSaving,
                  validator: (v) => _validateInt(v, 'Harga jual'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          if (_isEditing) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: AppColors.secondarySurface,
                borderRadius: AppRadius.secondaryButtonRadius,
              ),
              child: Text(
                'Stok saat ini: ${widget.product!.stock}. Perubahan stok produk existing dilakukan melalui menu Stok & Mutasi.',
                style: AppTypography.caption.copyWith(color: AppColors.primary),
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            AppTextField(
              label: 'Stok Minimum',
              controller: _minStockController,
              keyboardType: TextInputType.number,
              enabled: !_isSaving,
              validator: (v) => _validateInt(v, 'Stok minimum'),
            ),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Stok Awal',
                    controller: _stockController,
                    keyboardType: TextInputType.number,
                    enabled: !_isSaving,
                    validator: (v) => _validateInt(v, 'Stok awal'),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: AppTextField(
                    label: 'Stok Minimum',
                    controller: _minStockController,
                    keyboardType: TextInputType.number,
                    enabled: !_isSaving,
                    validator: (v) => _validateInt(v, 'Stok minimum'),
                  ),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Deskripsi (Opsional)',
            controller: _descController,
            enabled: !_isSaving,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.s8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Produk Aktif'),
            subtitle: const Text(
              'Produk nonaktif tidak ditampilkan di katalog kasir POS.',
            ),
            value: _isActive,
            activeTrackColor: AppColors.primary,
            onChanged: _isSaving ? null : (v) => setState(() => _isActive = v),
          ),
          const SizedBox(height: AppSpacing.s16),
          AppButton(
            label: _isEditing ? 'Simpan Perubahan' : 'Simpan Produk',
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
