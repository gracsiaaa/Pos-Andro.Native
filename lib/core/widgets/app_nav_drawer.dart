import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';

/// Role-scoped navigation drawer connecting all POS, Inventory, Finance, Report, and Admin modules (`DEC-015`).
class AppNavDrawer extends ConsumerWidget {
  const AppNavDrawer({super.key, required this.currentRoute});

  final String currentRoute;

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    Navigator.of(context).pop();
    final confirmed = await AppDialog.show(
      context,
      title: 'Keluar dari Sesi?',
      description:
          'Anda akan keluar dari akun aktif dan kembali ke layar masuk.',
      icon: Icons.logout_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (confirmed == true) {
      await ref.read(authStateProvider.notifier).logout();
    }
  }

  void _navigateTo(BuildContext context, String route) {
    Navigator.of(context).pop();
    if (currentRoute != route) {
      context.go(route);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).user;
    if (user == null) {
      return const Drawer(child: SizedBox.shrink());
    }

    final canDashboard = AuthorizationService.canAccessDashboard(user);
    final canManageInventory = AuthorizationService.canManageProducts(user);
    final canManageCash = AuthorizationService.canManageCash(user);
    final canViewReports = AuthorizationService.canViewReports(user);
    final canManageUsers = AuthorizationService.canManageUsers(user);

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.all(AppSpacing.s16),
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: BoxDecoration(
                color: AppColors.secondarySurface,
                borderRadius: AppRadius.dashboardCardRadius,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.point_of_sale_rounded,
                          color: AppColors.onPrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Text(
                          'POS',
                          style: AppTypography.sectionTitle.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  AppBadge(
                    label: user.roleDisplayName,
                    variant: AppBadgeVariant.information,
                    icon: Icons.verified_user_outlined,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                children: [
                  if (canDashboard)
                    _DrawerNavTile(
                      icon: Icons.dashboard_rounded,
                      label: 'Dashboard',
                      selected: currentRoute == AppRoutes.dashboard,
                      onTap: () => _navigateTo(context, AppRoutes.dashboard),
                    ),
                  _DrawerNavTile(
                    icon: Icons.point_of_sale_rounded,
                    label: 'Kasir POS',
                    selected: currentRoute == AppRoutes.pos,
                    onTap: () => _navigateTo(context, AppRoutes.pos),
                  ),
                  _DrawerNavTile(
                    icon: Icons.receipt_long_outlined,
                    label: 'Riwayat Transaksi',
                    selected: currentRoute == AppRoutes.transactions,
                    onTap: () => _navigateTo(context, AppRoutes.transactions),
                  ),
                  if (canManageInventory) ...[
                    const _DrawerSectionLabel('INVENTORI'),
                    _DrawerNavTile(
                      icon: Icons.inventory_2_outlined,
                      label: 'Produk',
                      selected: currentRoute == AppRoutes.products,
                      onTap: () => _navigateTo(context, AppRoutes.products),
                    ),
                    _DrawerNavTile(
                      icon: Icons.category_outlined,
                      label: 'Kategori',
                      selected: currentRoute == AppRoutes.categories,
                      onTap: () => _navigateTo(context, AppRoutes.categories),
                    ),
                    _DrawerNavTile(
                      icon: Icons.local_shipping_outlined,
                      label: 'Supplier',
                      selected: currentRoute == AppRoutes.suppliers,
                      onTap: () => _navigateTo(context, AppRoutes.suppliers),
                    ),
                    _DrawerNavTile(
                      icon: Icons.swap_vert_rounded,
                      label: 'Stok & Mutasi',
                      selected: currentRoute == AppRoutes.stock,
                      onTap: () => _navigateTo(context, AppRoutes.stock),
                    ),
                  ],
                  if (canManageCash || canViewReports) ...[
                    const _DrawerSectionLabel('KEUANGAN & LAPORAN'),
                    if (canManageCash)
                      _DrawerNavTile(
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Manajemen Kas',
                        selected: currentRoute == AppRoutes.cash,
                        onTap: () => _navigateTo(context, AppRoutes.cash),
                      ),
                    if (canViewReports)
                      _DrawerNavTile(
                        icon: Icons.bar_chart_rounded,
                        label: 'Laporan',
                        selected: currentRoute == AppRoutes.reports,
                        onTap: () => _navigateTo(context, AppRoutes.reports),
                      ),
                  ],
                  const _DrawerSectionLabel('AKUN'),
                  if (canManageUsers)
                    _DrawerNavTile(
                      icon: Icons.people_outline_rounded,
                      label: 'Manajemen User',
                      selected: currentRoute == AppRoutes.users,
                      onTap: () => _navigateTo(context, AppRoutes.users),
                    ),
                  _DrawerNavTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Profil & Pengaturan',
                    selected: currentRoute == AppRoutes.profile,
                    onTap: () => _navigateTo(context, AppRoutes.profile),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s12),
              child: _DrawerNavTile(
                icon: Icons.logout_rounded,
                label: 'Keluar',
                selected: false,
                isDestructive: true,
                onTap: () => _confirmLogout(context, ref),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerSectionLabel extends StatelessWidget {
  const _DrawerSectionLabel(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s12,
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s4,
      ),
      child: Text(title, style: AppTypography.caption),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final fg = isDestructive
        ? AppColors.error
        : selected
        ? AppColors.primary
        : AppColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: Material(
        color: selected ? AppColors.primarySoft : Colors.transparent,
        borderRadius: AppRadius.secondaryButtonRadius,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(icon, color: fg),
          title: Text(
            label,
            style: AppTypography.body.copyWith(
              color: fg,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.secondaryButtonRadius,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
