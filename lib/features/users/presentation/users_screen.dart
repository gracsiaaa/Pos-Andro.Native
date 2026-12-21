import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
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
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';

final usersListProvider = FutureProvider.autoDispose<List<UserModel>>((
  ref,
) async {
  final actor = ref.watch(authStateProvider.select((s) => s.user));
  if (actor == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  return ref.read(userServiceProvider).listUsers(actor);
});

final rolesListProvider = FutureProvider.autoDispose<List<RoleModel>>((
  ref,
) async {
  final actor = ref.watch(authStateProvider.select((s) => s.user));
  if (actor == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  return ref.read(userServiceProvider).listRoles(actor);
});

/// Admin-only User Management Screen (`USER-001`, `AUTH-BR-002`, `MOB-BR-011`).
class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  Future<void> _openUserForm(
    BuildContext context,
    WidgetRef ref, {
    UserModel? editing,
  }) async {
    final saved = await AppBottomSheet.show<bool>(
      context,
      title: editing == null ? 'Tambah Pengguna' : 'Ubah Pengguna',
      builder: (_) => _UserFormSheet(editing: editing),
    );
    if (saved == true) {
      ref.invalidate(usersListProvider);
    }
  }

  Future<void> _toggleActive(
    BuildContext context,
    WidgetRef ref,
    UserModel target,
  ) async {
    final actor = ref.read(authStateProvider).user;
    if (actor == null) return;

    final confirmed = await AppDialog.show(
      context,
      title: target.isActive ? 'Nonaktifkan Pengguna?' : 'Aktifkan Pengguna?',
      description: target.isActive
          ? 'Akun "${target.name}" tidak akan dapat masuk ke aplikasi.'
          : 'Akun "${target.name}" akan diaktifkan kembali.',
      icon: target.isActive
          ? Icons.person_off_outlined
          : Icons.person_add_alt_1_outlined,
      confirmLabel: target.isActive ? 'Nonaktifkan' : 'Aktifkan',
      isDestructive: target.isActive,
    );
    if (confirmed != true) return;

    try {
      await ref.read(userServiceProvider).toggleActive(actor, target.id);
      ref.invalidate(usersListProvider);
      if (context.mounted) {
        AppSnackbar.show(
          context,
          message: 'Status pengguna berhasil diperbarui.',
          type: AppSnackbarType.success,
        );
      }
    } on AppException catch (e) {
      if (context.mounted) {
        AppSnackbar.show(
          context,
          message: e.message,
          type: AppSnackbarType.error,
        );
      }
    }
  }

  Future<void> _deleteUser(
    BuildContext context,
    WidgetRef ref,
    UserModel target,
  ) async {
    final actor = ref.read(authStateProvider).user;
    if (actor == null) return;

    final confirmed = await AppDialog.show(
      context,
      title: 'Hapus Pengguna?',
      description:
          'Akun "${target.name}" akan dihapus permanen jika belum memiliki riwayat transaksi.',
      icon: Icons.delete_outline_rounded,
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (confirmed != true) return;

    try {
      await ref.read(userServiceProvider).deleteUser(actor, target.id);
      ref.invalidate(usersListProvider);
      if (context.mounted) {
        AppSnackbar.show(
          context,
          message: 'Pengguna berhasil dihapus.',
          type: AppSnackbarType.success,
        );
      }
    } on AppException catch (e) {
      if (context.mounted) {
        AppSnackbar.show(
          context,
          message: e.message,
          type: AppSnackbarType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersListProvider);
    final currentUser = ref.watch(authStateProvider).user;

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.users),
      appBar: AppBar(title: const Text('Manajemen User')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: () => _openUserForm(context, ref),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Tambah User'),
      ),
      body: SafeArea(
        child: usersAsync.when(
          loading: () =>
              const AppLoadingState(message: 'Memuat daftar pengguna...'),
          error: (err, _) => AppErrorState(
            message: err is AppException
                ? err.message
                : 'Gagal memuat daftar pengguna.',
            onRetry: () => ref.invalidate(usersListProvider),
          ),
          data: (users) {
            if (users.isEmpty) {
              return const AppEmptyState(
                icon: Icons.people_outline_rounded,
                title: 'Belum Ada Pengguna',
                description: 'Tambahkan akun baru untuk mulai menggunakan POS.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s12,
                AppSpacing.s16,
                88,
              ),
              itemCount: users.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppSpacing.s12),
              itemBuilder: (context, index) {
                final u = users[index];
                final isSelf = currentUser?.id == u.id;
                return AppCard(
                  showShadow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isSelf ? '${u.name} (Anda)' : u.name,
                                  style: AppTypography.cardTitle,
                                ),
                                const SizedBox(height: 2),
                                Text(u.email, style: AppTypography.caption),
                              ],
                            ),
                          ),
                          AppBadge(
                            label: u.isActive ? 'Aktif' : 'Nonaktif',
                            variant: u.isActive
                                ? AppBadgeVariant.success
                                : AppBadgeVariant.neutral,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AppBadge(
                            label: u.roleDisplayName,
                            variant: AppBadgeVariant.information,
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _openUserForm(context, ref, editing: u),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Ubah'),
                          ),
                          if (!isSelf) ...[
                            TextButton.icon(
                              onPressed: () => _toggleActive(context, ref, u),
                              icon: Icon(
                                u.isActive
                                    ? Icons.pause_circle_outline_rounded
                                    : Icons.play_circle_outline_rounded,
                                size: 18,
                              ),
                              label: Text(
                                u.isActive ? 'Nonaktifkan' : 'Aktifkan',
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _deleteUser(context, ref, u),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.error,
                              ),
                              label: Text(
                                'Hapus',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _UserFormSheet extends ConsumerStatefulWidget {
  const _UserFormSheet({this.editing});

  final UserModel? editing;

  @override
  ConsumerState<_UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends ConsumerState<_UserFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  final _passwordCtrl = TextEditingController();
  int? _selectedRoleId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.editing?.name ?? '');
    _emailCtrl = TextEditingController(text: widget.editing?.email ?? '');
    _selectedRoleId = widget.editing?.roleId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(List<RoleModel> roles) async {
    if (!(_formKey.currentState?.validate() ?? false) || _isSaving) return;
    final actor = ref.read(authStateProvider).user;
    if (actor == null) return;
    final roleId = _selectedRoleId ?? roles.first.id;

    setState(() => _isSaving = true);
    try {
      final editing = widget.editing;
      if (editing == null) {
        await ref
            .read(userServiceProvider)
            .createUser(
              actor,
              name: _nameCtrl.text,
              email: _emailCtrl.text,
              roleId: roleId,
              password: _passwordCtrl.text,
            );
      } else {
        await ref
            .read(userServiceProvider)
            .updateUser(
              actor,
              targetUserId: editing.id,
              name: _nameCtrl.text,
              email: _emailCtrl.text,
              roleId: roleId,
              newPassword: _passwordCtrl.text.isEmpty
                  ? null
                  : _passwordCtrl.text,
            );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
        AppSnackbar.show(
          context,
          message: editing == null
              ? 'Pengguna baru berhasil ditambahkan.'
              : 'Data pengguna berhasil diperbarui.',
          type: AppSnackbarType.success,
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        AppSnackbar.show(
          context,
          message: e.message,
          type: AppSnackbarType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rolesAsync = ref.watch(rolesListProvider);
    final isCreate = widget.editing == null;

    return rolesAsync.when(
      loading: () => const AppLoadingState(message: 'Memuat daftar peran...'),
      error: (err, _) => AppErrorState(
        message: err is AppException ? err.message : 'Gagal memuat peran.',
      ),
      data: (roles) {
        final effectiveRoleId = _selectedRoleId ?? roles.first.id;
        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: _nameCtrl,
                label: 'Nama Lengkap',
                hintText: 'Masukkan nama pengguna',
                prefixIcon: Icons.person_outline_rounded,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama wajib diisi.'
                    : null,
              ),
              const SizedBox(height: AppSpacing.s16),
              AppTextField(
                controller: _emailCtrl,
                label: 'Email',
                hintText: 'nama@pos.test',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: BusinessValidators.validateEmail,
              ),
              const SizedBox(height: AppSpacing.s16),
              Text(
                'Peran',
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.s8),
              DropdownButtonFormField<int>(
                initialValue: effectiveRoleId,
                items: roles
                    .map(
                      (r) => DropdownMenuItem<int>(
                        value: r.id,
                        child: Text(r.displayName),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedRoleId = v),
              ),
              const SizedBox(height: AppSpacing.s16),
              AppTextField(
                controller: _passwordCtrl,
                label: isCreate ? 'Kata Sandi' : 'Kata Sandi Baru (Opsional)',
                hintText: 'Minimal 8 karakter',
                prefixIcon: Icons.lock_outline_rounded,
                enablePasswordToggle: true,
                validator: (v) {
                  if (isCreate) {
                    return BusinessValidators.validateNewPassword(v);
                  }
                  if (v != null && v.isNotEmpty) {
                    return BusinessValidators.validateNewPassword(v);
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.s20),
              AppButton(
                label: isCreate ? 'Simpan Pengguna' : 'Simpan Perubahan',
                isLoading: _isSaving,
                onPressed: () => _submit(roles),
              ),
            ],
          ),
        );
      },
    );
  }
}
