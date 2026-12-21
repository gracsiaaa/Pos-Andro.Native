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
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_bottom_sheet.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/categories/data/category_model.dart';
import 'package:pos_andro/features/categories/presentation/category_products_screen.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';
import 'package:pos_andro/features/products/presentation/inventory_providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  void _invalidate(WidgetRef ref) {
    ref.invalidate(categoriesListProvider);
    ref.invalidate(posCategoriesProvider);
    ref.invalidate(productsListProvider);
    ref.invalidate(posCatalogProvider);
  }

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    CategoryModel? category,
  }) async {
    final saved = await AppBottomSheet.show<bool>(
      context,
      title: category == null ? 'Tambah Kategori' : 'Ubah Kategori',
      builder: (_) => _CategoryFormSheet(category: category),
    );
    if (saved == true && context.mounted) {
      _invalidate(ref);
      AppSnackbar.show(
        context,
        message: category == null
            ? 'Kategori baru berhasil ditambahkan.'
            : 'Kategori berhasil diperbarui.',
        type: AppSnackbarType.success,
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    CategoryModel category,
  ) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    final confirmed = await AppDialog.show(
      context,
      title: 'Hapus Kategori?',
      description:
          'Kategori "${category.name}" akan dihapus permanen. Kategori yang masih memiliki produk tidak dapat dihapus.',
      icon: Icons.delete_outline_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (confirmed != true) return;

    try {
      await ref.read(productServiceProvider).deleteCategory(user, category.id);
      if (!context.mounted) return;
      _invalidate(ref);
      AppSnackbar.show(
        context,
        message: 'Kategori "${category.name}" berhasil dihapus.',
        type: AppSnackbarType.success,
      );
    } on AppException catch (e) {
      if (!context.mounted) return;
      AppSnackbar.show(
        context,
        message: e.message,
        type: AppSnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.categories),
      appBar: AppBar(
        title: const Text('Kategori Produk'),
        actions: [
          IconButton(
            tooltip: 'Tambah Kategori',
            onPressed: () => _openForm(context, ref),
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context, ref),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Kategori'),
      ),
      body: SafeArea(
        child: categoriesAsync.when(
          loading: () =>
              const AppLoadingState(message: 'Memuat daftar kategori...'),
          error: (error, _) {
            final msg = error is AppException
                ? error.message
                : 'Gagal memuat kategori.';
            return AppErrorState(
              message: msg,
              onRetry: () => ref.invalidate(categoriesListProvider),
            );
          },
          data: (categories) {
            if (categories.isEmpty) {
              return AppEmptyState(
                icon: Icons.category_outlined,
                title: 'Belum Ada Kategori',
                description:
                    'Tambahkan kategori untuk mengelompokkan produk Anda.',
                actionLabel: 'Tambah Kategori',
                onAction: () => _openForm(context, ref),
              );
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => _invalidate(ref),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s12,
                  AppSpacing.s16,
                  88,
                ),
                itemCount: categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.s12),
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  return AppCard(
                    showShadow: true,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => CategoryProductsScreen(category: cat),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(cat.name, style: AppTypography.cardTitle),
                              const SizedBox(height: 2),
                              Text(
                                'Slug: ${cat.slug}',
                                style: AppTypography.caption,
                              ),
                              if (cat.description != null &&
                                  cat.description!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.s4),
                                Text(
                                  cat.description!,
                                  style: AppTypography.bodySecondary,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.s8),
                              AppBadge(
                                label: '${cat.productCount} produk',
                                variant: cat.productCount > 0
                                    ? AppBadgeVariant.information
                                    : AppBadgeVariant.neutral,
                              ),
                              const SizedBox(height: AppSpacing.s8),
                              Text(
                                'Lihat produk ›',
                                style: AppTypography.body.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Ubah ${cat.name}',
                          onPressed: () =>
                              _openForm(context, ref, category: cat),
                          constraints: const BoxConstraints(
                            minWidth: AppDimensions.minTouchTarget,
                            minHeight: AppDimensions.minTouchTarget,
                          ),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus ${cat.name}',
                          onPressed: () => _confirmDelete(context, ref, cat),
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
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CategoryFormSheet extends ConsumerStatefulWidget {
  const _CategoryFormSheet({this.category});

  final CategoryModel? category;

  @override
  ConsumerState<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<_CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _descController = TextEditingController(
      text: widget.category?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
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
      if (widget.category == null) {
        await service.createCategory(
          user,
          name: _nameController.text,
          description: _descController.text,
        );
      } else {
        await service.updateCategory(
          user,
          categoryId: widget.category!.id,
          name: _nameController.text,
          description: _descController.text,
        );
      }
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
          _errorMessage = 'Gagal menyimpan kategori.';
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
            label: 'Nama Kategori',
            hintText: 'Contoh: Minuman Dingin',
            controller: _nameController,
            enabled: !_isSaving,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Nama kategori wajib diisi.'
                : null,
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Deskripsi (Opsional)',
            controller: _descController,
            enabled: !_isSaving,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.s16),
          AppButton(
            label: widget.category == null
                ? 'Simpan Kategori'
                : 'Simpan Perubahan',
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
