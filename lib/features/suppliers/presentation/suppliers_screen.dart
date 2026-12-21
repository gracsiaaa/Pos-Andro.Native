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
import 'package:pos_andro/core/utils/business_validators.dart';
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
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/products/presentation/inventory_providers.dart';
import 'package:pos_andro/features/suppliers/data/supplier_model.dart';

class SuppliersScreen extends ConsumerWidget {
  const SuppliersScreen({super.key});

  void _invalidate(WidgetRef ref) {
    ref.invalidate(suppliersListProvider);
    ref.invalidate(productsListProvider);
  }

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    SupplierModel? supplier,
  }) async {
    final saved = await AppBottomSheet.show<bool>(
      context,
      title: supplier == null ? 'Tambah Supplier' : 'Ubah Supplier',
      builder: (_) => _SupplierFormSheet(supplier: supplier),
    );
    if (saved == true && context.mounted) {
      _invalidate(ref);
      AppSnackbar.show(
        context,
        message: supplier == null
            ? 'Supplier baru berhasil ditambahkan.'
            : 'Data supplier berhasil diperbarui.',
        type: AppSnackbarType.success,
      );
    }
  }

  Future<void> _openDetail(BuildContext context, SupplierModel supplier) async {
    await AppBottomSheet.show<void>(
      context,
      title: 'Detail Supplier',
      builder: (_) => _SupplierDetailSheet(supplierId: supplier.id),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    SupplierModel supplier,
  ) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    final confirmed = await AppDialog.show(
      context,
      title: 'Hapus Supplier?',
      description:
          'Supplier "${supplier.name}" akan dihapus. Produk yang terhubung tetap tersimpan dengan supplier dikosongkan.',
      icon: Icons.delete_outline_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (confirmed != true) return;

    try {
      await ref.read(productServiceProvider).deleteSupplier(user, supplier.id);
      if (!context.mounted) return;
      _invalidate(ref);
      AppSnackbar.show(
        context,
        message: 'Supplier "${supplier.name}" berhasil dihapus.',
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
    final suppliersAsync = ref.watch(suppliersListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.suppliers),
      appBar: AppBar(
        title: const Text('Manajemen Supplier'),
        actions: [
          IconButton(
            tooltip: 'Tambah Supplier',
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
        label: const Text('Supplier'),
      ),
      body: SafeArea(
        child: suppliersAsync.when(
          loading: () =>
              const AppLoadingState(message: 'Memuat daftar supplier...'),
          error: (error, _) {
            final msg = error is AppException
                ? error.message
                : 'Gagal memuat supplier.';
            return AppErrorState(
              message: msg,
              onRetry: () => ref.invalidate(suppliersListProvider),
            );
          },
          data: (suppliers) {
            if (suppliers.isEmpty) {
              return AppEmptyState(
                icon: Icons.local_shipping_outlined,
                title: 'Belum Ada Supplier',
                description:
                    'Tambahkan data pemasok untuk melacak asal produk.',
                actionLabel: 'Tambah Supplier',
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
                itemCount: suppliers.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.s12),
                itemBuilder: (context, index) {
                  final s = suppliers[index];
                  return AppCard(
                    showShadow: true,
                    onTap: () => _openDetail(context, s),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.name, style: AppTypography.cardTitle),
                              if (s.contactPerson != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Kontak: ${s.contactPerson}',
                                  style: AppTypography.bodySecondary,
                                ),
                              ],
                              if (s.phone != null || s.email != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    if (s.phone != null) s.phone!,
                                    if (s.email != null) s.email!,
                                  ].join(' • '),
                                  style: AppTypography.caption,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.s8),
                              AppBadge(
                                label: '${s.productCount} produk',
                                variant: s.productCount > 0
                                    ? AppBadgeVariant.information
                                    : AppBadgeVariant.neutral,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Ubah ${s.name}',
                          onPressed: () => _openForm(context, ref, supplier: s),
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
                          tooltip: 'Hapus ${s.name}',
                          onPressed: () => _confirmDelete(context, ref, s),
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

class _SupplierDetailSheet extends ConsumerWidget {
  const _SupplierDetailSheet({required this.supplierId});

  final int supplierId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(supplierDetailProvider(supplierId));

    return detailAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.s24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) {
        final msg = error is AppException
            ? error.message
            : 'Gagal memuat detail supplier.';
        return Text(msg, style: AppTypography.body);
      },
      data: (detail) {
        final s = detail.supplier;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.name, style: AppTypography.sectionTitle),
            const SizedBox(height: AppSpacing.s8),
            if (s.contactPerson != null)
              _InfoRow(label: 'Narahubung', value: s.contactPerson!),
            if (s.phone != null) _InfoRow(label: 'Telepon', value: s.phone!),
            if (s.email != null) _InfoRow(label: 'Email', value: s.email!),
            if (s.address != null) _InfoRow(label: 'Alamat', value: s.address!),
            const Divider(height: AppSpacing.s24, color: AppColors.border),
            Text(
              'Produk Terkait (${detail.products.length})',
              style: AppTypography.cardTitle,
            ),
            const SizedBox(height: AppSpacing.s8),
            if (detail.products.isEmpty)
              const Text(
                'Belum ada produk yang terhubung dengan supplier ini.',
                style: AppTypography.bodySecondary,
              )
            else
              ...detail.products.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.s12),
                    decoration: BoxDecoration(
                      color: AppColors.inputBackground,
                      borderRadius: AppRadius.secondaryButtonRadius,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: AppTypography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'SKU: ${p.sku} • Stok ${p.stock}',
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Text(
                          CurrencyFormatter.format(p.sellingPrice),
                          style: AppTypography.body.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: AppTypography.bodySecondary),
          ),
          Expanded(child: Text(value, style: AppTypography.body)),
        ],
      ),
    );
  }
}

class _SupplierFormSheet extends ConsumerStatefulWidget {
  const _SupplierFormSheet({this.supplier});

  final SupplierModel? supplier;

  @override
  ConsumerState<_SupplierFormSheet> createState() => _SupplierFormSheetState();
}

class _SupplierFormSheetState extends ConsumerState<_SupplierFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final s = widget.supplier;
    _nameController = TextEditingController(text: s?.name ?? '');
    _contactController = TextEditingController(text: s?.contactPerson ?? '');
    _phoneController = TextEditingController(text: s?.phone ?? '');
    _emailController = TextEditingController(text: s?.email ?? '');
    _addressController = TextEditingController(text: s?.address ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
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
      if (widget.supplier == null) {
        await service.createSupplier(
          user,
          name: _nameController.text,
          contactPerson: _contactController.text,
          phone: _phoneController.text,
          email: _emailController.text,
          address: _addressController.text,
        );
      } else {
        await service.updateSupplier(
          user,
          supplierId: widget.supplier!.id,
          name: _nameController.text,
          contactPerson: _contactController.text,
          phone: _phoneController.text,
          email: _emailController.text,
          address: _addressController.text,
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
          _errorMessage = 'Gagal menyimpan supplier.';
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
            label: 'Nama Supplier',
            hintText: 'Contoh: PT Sumber Makmur',
            controller: _nameController,
            enabled: !_isSaving,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Nama supplier wajib diisi.'
                : null,
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Narahubung (Opsional)',
            controller: _contactController,
            enabled: !_isSaving,
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Telepon (Opsional)',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            enabled: !_isSaving,
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Email (Opsional)',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            enabled: !_isSaving,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              return BusinessValidators.validateEmail(v);
            },
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Alamat (Opsional)',
            controller: _addressController,
            enabled: !_isSaving,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.s16),
          AppButton(
            label: widget.supplier == null
                ? 'Simpan Supplier'
                : 'Simpan Perubahan',
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
