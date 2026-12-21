import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_section_header.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_notifier.dart';
import 'package:pos_andro/features/dashboard/presentation/widgets/sales_profit_chart.dart';
import 'package:pos_andro/features/reports/data/report_models.dart';

/// SQLite-backed Owner & Admin Dashboard (`DASH-001`, `DASH-002`, `DASH-003`).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).user;
    final dashboardAsync = ref.watch(dashboardProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.dashboard),
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Buka POS',
            onPressed: () => context.go(AppRoutes.pos),
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            icon: const Icon(Icons.point_of_sale_rounded),
          ),
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: () => ref.read(dashboardProvider.notifier).refresh(),
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => _confirmLogout(context, ref),
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: dashboardAsync.when(
          loading: () =>
              const AppLoadingState(message: 'Memuat ringkasan dashboard...'),
          error: (error, _) {
            final msg = error is AppException
                ? error.message
                : 'Gagal memuat data dashboard. Silakan coba lagi.';
            return AppErrorState(
              message: msg,
              onRetry: () => ref.read(dashboardProvider.notifier).refresh(),
            );
          },
          data: (data) => RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.read(dashboardProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s12,
                AppSpacing.s16,
                AppSpacing.s24,
              ),
              children: [
                if (user != null) ...[
                  _GreetingHeader(
                    userName: user.name,
                    roleDisplayName: user.roleDisplayName,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  const _QuickModuleShortcuts(),
                  const SizedBox(height: AppSpacing.s16),
                ],
                const AppSectionHeader(
                  title: 'Ringkasan Hari Ini',
                  subtitle: 'Dihitung langsung dari transaksi & kas SQLite',
                ),
                const SizedBox(height: AppSpacing.s12),
                _MetricsGrid(metrics: data.metrics),
                const SizedBox(height: AppSpacing.s24),
                const AppSectionHeader(
                  title: 'Tren Penjualan & Laba (7 Hari)',
                  subtitle: 'Ketuk batang grafik untuk rincian per tanggal',
                ),
                const SizedBox(height: AppSpacing.s12),
                SalesProfitChart(points: data.chartPoints),
                const SizedBox(height: AppSpacing.s24),
                const AppSectionHeader(
                  title: 'Produk Terlaris Bulan Ini',
                  subtitle: 'Top 5 berdasarkan jumlah terjual',
                ),
                const SizedBox(height: AppSpacing.s12),
                _TopProductsSection(products: data.topProducts),
                const SizedBox(height: AppSpacing.s24),
                const AppSectionHeader(
                  title: 'Transaksi Terbaru',
                  subtitle: '5 transaksi terakhir di sistem',
                ),
                const SizedBox(height: AppSpacing.s12),
                _RecentTransactionsSection(
                  transactions: data.recentTransactions,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({
    required this.userName,
    required this.roleDisplayName,
  });

  final String userName;
  final String roleDisplayName;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = DateFormatter.greetingForHour(now.hour);

    return AppCard(
      borderRadius: AppRadius.dashboardCardRadius,
      showShadow: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppDimensions.iconContainerMedium,
            height: AppDimensions.iconContainerMedium,
            decoration: BoxDecoration(
              color: AppColors.secondarySurface,
              borderRadius: BorderRadius.circular(AppRadius.iconContainer),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: AppColors.primary,
              size: AppDimensions.iconLarge,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$greeting, $userName', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  DateFormatter.formatFullDayDate(now),
                  style: AppTypography.caption,
                ),
                const SizedBox(height: AppSpacing.s8),
                AppBadge(
                  label: roleDisplayName,
                  variant: AppBadgeVariant.information,
                  icon: Icons.verified_user_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickModuleShortcuts extends StatelessWidget {
  const _QuickModuleShortcuts();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s8,
      children: [
        ActionChip(
          avatar: const Icon(
            Icons.point_of_sale_rounded,
            size: 18,
            color: AppColors.primary,
          ),
          label: const Text('Kasir POS'),
          onPressed: () => context.go(AppRoutes.pos),
        ),
        ActionChip(
          avatar: const Icon(
            Icons.inventory_2_outlined,
            size: 18,
            color: AppColors.primary,
          ),
          label: const Text('Produk'),
          onPressed: () => context.go(AppRoutes.products),
        ),
        ActionChip(
          avatar: const Icon(
            Icons.category_outlined,
            size: 18,
            color: AppColors.primary,
          ),
          label: const Text('Kategori'),
          onPressed: () => context.go(AppRoutes.categories),
        ),
        ActionChip(
          avatar: const Icon(
            Icons.local_shipping_outlined,
            size: 18,
            color: AppColors.primary,
          ),
          label: const Text('Supplier'),
          onPressed: () => context.go(AppRoutes.suppliers),
        ),
        ActionChip(
          avatar: const Icon(
            Icons.swap_vert_rounded,
            size: 18,
            color: AppColors.primary,
          ),
          label: const Text('Stok & Mutasi'),
          onPressed: () => context.go(AppRoutes.stock),
        ),
      ],
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.metrics});

  final DashboardMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      _MetricCard(
        title: 'Penjualan Hari Ini',
        value: CurrencyFormatter.format(metrics.todaySales),
        subtitle: 'Bulan ini: ${CurrencyFormatter.format(metrics.monthSales)}',
        icon: Icons.payments_outlined,
        iconBg: AppColors.primarySoft,
        iconColor: AppColors.primary,
      ),
      _MetricCard(
        title: 'Transaksi Hari Ini',
        value: '${metrics.todayTransactions}',
        subtitle: 'Bulan ini: ${metrics.monthTransactions} selesai',
        icon: Icons.receipt_long_outlined,
        iconBg: AppColors.infoBackground,
        iconColor: AppColors.infoForeground,
      ),
      _MetricCard(
        title: 'Laba Kotor Hari Ini',
        value: CurrencyFormatter.format(metrics.todayProfit),
        subtitle: 'Berbasis harga beli historis',
        icon: Icons.trending_up_rounded,
        iconBg: AppColors.successSoft,
        iconColor: AppColors.success,
      ),
      _MetricCard(
        title: 'Stok Menipis',
        value: '${metrics.lowStockCount} Produk',
        subtitle: '${metrics.outOfStockCount} produk stok habis',
        icon: Icons.inventory_2_outlined,
        iconBg: AppColors.warningSoft,
        iconColor: AppColors.warning,
      ),
    ];

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: AppSpacing.s12),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: AppSpacing.s12),
            Expanded(child: cards[3]),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        _MetricCard(
          title: 'Saldo Kas Hari Ini',
          value: CurrencyFormatter.format(metrics.todayCashBalance),
          subtitle:
              'Masuk ${CurrencyFormatter.format(metrics.todayCashIn)} • Keluar ${CurrencyFormatter.format(metrics.todayCashOut)}',
          icon: Icons.account_balance_wallet_outlined,
          iconBg: AppColors.secondarySurface,
          iconColor: AppColors.primary,
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      borderRadius: AppRadius.dashboardCardRadius,
      showShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppDimensions.iconContainerSmall,
            height: AppDimensions.iconContainerSmall,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: AppDimensions.iconMedium),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(title, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.sectionTitle.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _TopProductsSection extends StatelessWidget {
  const _TopProductsSection({required this.products});

  final List<TopSellingProduct> products;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const AppCard(
        borderRadius: AppRadius.dashboardCardRadius,
        child: AppEmptyState(
          icon: Icons.star_outline_rounded,
          title: 'Belum Ada Penjualan Bulan Ini',
          description:
              'Produk terlaris akan muncul setelah ada transaksi selesai.',
        ),
      );
    }

    return AppCard(
      padding: EdgeInsets.zero,
      borderRadius: AppRadius.dashboardCardRadius,
      showShadow: true,
      child: Column(
        children: List<Widget>.generate(products.length, (index) {
          final item = products[index];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: index == 0
                            ? AppColors.primarySoft
                            : AppColors.inputBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.totalQuantity} terjual',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          CurrencyFormatter.format(item.totalRevenue),
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (index < products.length - 1)
                const Divider(height: 1, color: AppColors.border),
            ],
          );
        }),
      ),
    );
  }
}

class _RecentTransactionsSection extends StatelessWidget {
  const _RecentTransactionsSection({required this.transactions});

  final List<RecentTransactionSummary> transactions;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const AppCard(
        borderRadius: AppRadius.dashboardCardRadius,
        child: AppEmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Belum Ada Transaksi',
          description: 'Transaksi penjualan terbaru akan tampil di sini.',
        ),
      );
    }

    return AppCard(
      padding: EdgeInsets.zero,
      borderRadius: AppRadius.dashboardCardRadius,
      showShadow: true,
      child: Column(
        children: List<Widget>.generate(transactions.length, (index) {
          final tx = transactions[index];
          final isCompleted = tx.status == AppConstants.statusCompleted;
          final methodLabel = switch (tx.paymentMethod) {
            AppConstants.paymentCash => 'Tunai',
            AppConstants.paymentDebit => 'Debit',
            AppConstants.paymentQris => 'QRIS',
            _ => tx.paymentMethod.toUpperCase(),
          };

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.invoiceNumber,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${tx.cashierName} • $methodLabel • ${DateFormatter.formatIsoDateTime(tx.createdAt)}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              CurrencyFormatter.format(tx.total),
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          AppBadge(
                            label: isCompleted ? 'Selesai' : 'Void',
                            variant: isCompleted
                                ? AppBadgeVariant.success
                                : AppBadgeVariant.error,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (index < transactions.length - 1)
                const Divider(height: 1, color: AppColors.border),
            ],
          );
        }),
      ),
    );
  }
}
