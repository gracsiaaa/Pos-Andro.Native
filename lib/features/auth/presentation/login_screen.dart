import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/demo_seeder.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';

/// Offline login screen aligned with `Referensi-Login-POS.png` & `DESIGN_SYSTEM.md` (`AUTH-002`, `DEC-016`).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocusNode = FocusNode();

  bool _rememberDevice = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _applyDemoQuickFill({
    required String email,
    required String password,
    required String roleLabel,
  }) {
    ref.read(authStateProvider.notifier).clearError();
    _emailController.text = email;
    _passwordController.text = password;
    AppSnackbar.show(
      context,
      message: 'Akun demo $roleLabel diisi. Tekan Masuk untuk verifikasi.',
      type: AppSnackbarType.information,
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    try {
      await ref
          .read(authStateProvider.notifier)
          .login(
            email: _emailController.text,
            password: _passwordController.text,
            rememberDevice: _rememberDevice,
          );
    } on AppException catch (e) {
      if (mounted) {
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
    final authState = ref.watch(authStateProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s24,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - AppSpacing.s48).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: AppSpacing.s24),
                        _buildLoginCard(authState),
                        const SizedBox(height: AppSpacing.s16),
                        _buildQuickFillCard(authState.isBusy),
                        const SizedBox(height: AppSpacing.s16),
                        _buildOfflineInfoBanner(),
                        const SizedBox(height: AppSpacing.s16),
                        _buildStatusPill(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: AppDimensions.iconContainerLarge,
              height: AppDimensions.iconContainerLarge,
              decoration: BoxDecoration(
                color: AppColors.secondarySurface,
                borderRadius: BorderRadius.circular(AppRadius.iconContainer),
              ),
              child: const Icon(
                Icons.point_of_sale_rounded,
                color: AppColors.primary,
                size: 32,
              ),
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: AppDimensions.statusDotSize,
                height: AppDimensions.statusDotSize,
                decoration: BoxDecoration(
                  color: AppColors.turquoiseAccent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: AppTypography.display,
            children: [
              const TextSpan(text: 'Masuk ke '),
              TextSpan(
                text: AppConstants.appName,
                style: AppTypography.display.copyWith(color: AppColors.primary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        const Text(
          'Sistem Point of Sale Offline',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary,
        ),
      ],
    );
  }

  Widget _buildLoginCard(AuthState authState) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s20),
      borderRadius: AppRadius.formCardRadius,
      showShadow: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (authState.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.s12),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: AppRadius.secondaryButtonRadius,
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(
                        authState.errorMessage!,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
            ],
            AppTextField(
              label: 'Email',
              trailingLabel: 'Akun Lokal',
              hintText: 'nama@pos.test',
              prefixIcon: Icons.email_outlined,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              enabled: !authState.isBusy,
              validator: BusinessValidators.validateEmail,
              onFieldSubmitted: (_) => _passwordFocusNode.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.s16),
            AppTextField(
              label: 'Kata Sandi',
              trailingLabel: 'Min. 8 karakter',
              hintText: 'Masukkan kata sandi',
              prefixIcon: Icons.lock_outline_rounded,
              controller: _passwordController,
              focusNode: _passwordFocusNode,
              textInputAction: TextInputAction.done,
              enablePasswordToggle: true,
              enabled: !authState.isBusy,
              validator: BusinessValidators.validateLoginPassword,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.s8),
            InkWell(
              onTap: authState.isBusy
                  ? null
                  : () {
                      setState(() {
                        _rememberDevice = !_rememberDevice;
                      });
                    },
              borderRadius: AppRadius.secondaryButtonRadius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppDimensions.minTouchTarget,
                ),
                child: Row(
                  children: [
                    Checkbox(
                      value: _rememberDevice,
                      activeColor: AppColors.primary,
                      onChanged: authState.isBusy
                          ? null
                          : (val) {
                              setState(() {
                                _rememberDevice = val ?? false;
                              });
                            },
                    ),
                    const Expanded(
                      child: Text(
                        'Ingat perangkat ini',
                        style: AppTypography.body,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            AppButton(
              label: 'Masuk',
              leadingIcon: Icons.login_rounded,
              isLoading: authState.isBusy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickFillCard(bool isBusy) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      borderRadius: AppRadius.productCardRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bolt_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Isi Cepat Akun Demo',
                  style: AppTypography.cardTitle.copyWith(fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          const Text(
            'Pilih peran untuk mengisi formulir login demo offline.',
            style: AppTypography.caption,
          ),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              _QuickFillChip(
                label: 'Owner',
                icon: Icons.analytics_outlined,
                enabled: !isBusy,
                onTap: () => _applyDemoQuickFill(
                  email: AppConstants.demoOwnerEmail,
                  password: DemoAccountSecrets.ownerPassword,
                  roleLabel: 'Owner',
                ),
              ),
              _QuickFillChip(
                label: 'Admin',
                icon: Icons.admin_panel_settings_outlined,
                enabled: !isBusy,
                onTap: () => _applyDemoQuickFill(
                  email: AppConstants.demoAdminEmail,
                  password: DemoAccountSecrets.adminPassword,
                  roleLabel: 'Admin',
                ),
              ),
              _QuickFillChip(
                label: 'Kasir',
                icon: Icons.point_of_sale_outlined,
                enabled: !isBusy,
                onTap: () => _applyDemoQuickFill(
                  email: AppConstants.demoCashierEmail,
                  password: DemoAccountSecrets.cashierPassword,
                  roleLabel: 'Kasir',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.infoBackground,
        borderRadius: AppRadius.productCardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.turquoiseAccent.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.offline_pin_outlined,
              size: 20,
              color: AppColors.infoForeground,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Operasional Offline Mandiri',
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.infoForeground,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  'Autentikasi dan data transaksi tersimpan aman di database SQLite perangkat.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.infoForeground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s8,
        ),
        decoration: BoxDecoration(
          color: AppColors.secondarySurface,
          borderRadius: AppRadius.pillRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Flexible(
              child: Text(
                'Mode Offline Aktif • SQLite Lokal',
                style: AppTypography.caption.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickFillChip extends StatelessWidget {
  const _QuickFillChip({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.inputBackground,
      borderRadius: AppRadius.secondaryButtonRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  label,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
