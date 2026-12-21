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
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_section_header.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';

/// Personal Profile, Password Change (`PROFILE-001`), and Admin-only Demo Data Reset (`DEMO-001`).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  final _currentPwdCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();

  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _resettingDemo = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).user;
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _emailCtrl = TextEditingController(text: user?.email ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _currentPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!(_profileFormKey.currentState?.validate() ?? false) ||
        _savingProfile) {
      return;
    }
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    setState(() => _savingProfile = true);
    try {
      await ref
          .read(authServiceProvider)
          .updateOwnProfile(user, name: _nameCtrl.text, email: _emailCtrl.text);
      await ref.read(authStateProvider.notifier).revalidateCurrentSession();
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Profil berhasil diperbarui.',
          type: AppSnackbarType.success,
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: e.message,
          type: AppSnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    if (!(_passwordFormKey.currentState?.validate() ?? false) ||
        _savingPassword) {
      return;
    }
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    setState(() => _savingPassword = true);
    try {
      await ref
          .read(authServiceProvider)
          .changeOwnPassword(
            user,
            currentPassword: _currentPwdCtrl.text,
            newPassword: _newPwdCtrl.text,
          );
      _currentPwdCtrl.clear();
      _newPwdCtrl.clear();
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Kata sandi berhasil diperbarui.',
          type: AppSnackbarType.success,
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: e.message,
          type: AppSnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  Future<void> _resetDemoData() async {
    if (_resettingDemo) return;
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    final confirmed = await AppDialog.show(
      context,
      title: 'Reset Seluruh Data Demo?',
      description: 'Seluruh transaksi, stok, produk, kas, dan pengguna akan dikembalikan ke data demo awal secara atomik. Tindakan ini tidak dapat dibatalkan. Setelah reset, silakan masuk kembali.',
      icon: Icons.restart_alt_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Ya, Reset Data Demo',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _resettingDemo = true);
    try {
      AuthorizationService.requireCanResetDemoData(user);
      await ref.read(authStateProvider.notifier).resetDemoData();
    } on AppException catch (e) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: e.message,
          type: AppSnackbarType.error,
        );
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Reset gagal. Cek ruang penyimpanan lalu coba kembali.',
          type: AppSnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _resettingDemo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    if (user == null) return const SizedBox.shrink();

    final canResetDemo = AuthorizationService.canResetDemoData(user);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.profile),
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            AppCard(
              showShadow: true,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.secondarySurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: AppTypography.cardTitle),
                        Text(user.email, style: AppTypography.caption),
                        const SizedBox(height: AppSpacing.s4),
                        AppBadge(
                          label: user.roleDisplayName,
                          variant: AppBadgeVariant.information,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            const AppSectionHeader(title: 'Informasi Profil'),
            const SizedBox(height: AppSpacing.s12),
            AppCard(
              child: Form(
                key: _profileFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _nameCtrl,
                      label: 'Nama',
                      prefixIcon: Icons.badge_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    AppTextField(
                      controller: _emailCtrl,
                      label: 'Email',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: BusinessValidators.validateEmail,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    AppButton(
                      label: 'Simpan Profil',
                      isLoading: _savingProfile,
                      onPressed: _saveProfile,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            const AppSectionHeader(title: 'Ubah Kata Sandi'),
            const SizedBox(height: AppSpacing.s12),
            AppCard(
              child: Form(
                key: _passwordFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _currentPwdCtrl,
                      label: 'Kata Sandi Saat Ini',
                      prefixIcon: Icons.lock_outline_rounded,
                      enablePasswordToggle: true,
                      validator: BusinessValidators.validateLoginPassword,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    AppTextField(
                      controller: _newPwdCtrl,
                      label: 'Kata Sandi Baru',
                      hintText: 'Minimal 8 karakter',
                      prefixIcon: Icons.lock_reset_rounded,
                      enablePasswordToggle: true,
                      validator: BusinessValidators.validateNewPassword,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    AppButton(
                      label: 'Perbarui Kata Sandi',
                      variant: AppButtonVariant.secondary,
                      isLoading: _savingPassword,
                      onPressed: _changePassword,
                    ),
                  ],
                ),
              ),
            ),
            if (canResetDemo) ...[
              const SizedBox(height: AppSpacing.s24),
              const AppSectionHeader(
                title: 'Data Demonstrasi (Khusus Admin)',
                subtitle:
                    'Mengembalikan seluruh database SQLite ke kondisi awal',
              ),
              const SizedBox(height: AppSpacing.s12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Gunakan fitur ini untuk mengulang skenario demo akademik (3 akun, 8 kategori, 5 supplier, 50 produk, 100 transaksi 30 hari).',
                      style: AppTypography.bodySecondary,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    AppButton(
                      label: 'Reset Data Demo',
                      variant: AppButtonVariant.danger,
                      leadingIcon: Icons.restart_alt_rounded,
                      isLoading: _resettingDemo,
                      onPressed: _resetDemoData,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.s24),
          ],
        ),
      ),
    );
  }
}
