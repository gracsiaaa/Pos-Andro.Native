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
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_section_header.dart';
import 'package:pos_andro/core/widgets/app_segmented_control.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/reports/data/report_models.dart';

class ReportRangeState {
  const ReportRangeState({
    required this.startDate,
    required this.endDate,
    required this.preset,
  });

  final String startDate;
  final String endDate;
  final String preset; // 'today', '7d', '30d', 'custom'
}

class ReportRangeNotifier extends Notifier<ReportRangeState> {
  @override
  ReportRangeState build() => _buildPreset('30d');

  ReportRangeState _buildPreset(String preset) {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day);
    final start = switch (preset) {
      'today' => end,
      '7d' => end.subtract(const Duration(days: 6)),
      _ => end.subtract(const Duration(days: 29)),
    };
    return ReportRangeState(
      startDate: DateFormatter.toIsoDate(start),
      endDate: DateFormatter.toIsoDate(end),
      preset: preset,
    );
  }

  void setPreset(String preset) => state = _buildPreset(preset);

  void setCustomRange(DateTime start, DateTime end) {
    state = ReportRangeState(
      startDate: DateFormatter.toIsoDate(start),
      endDate: DateFormatter.toIsoDate(end),
      preset: 'custom',
    );
  }
}

final reportRangeProvider =
    NotifierProvider<ReportRangeNotifier, ReportRangeState>(
      ReportRangeNotifier.new,
    );

final salesReportProvider = FutureProvider.autoDispose<SalesReportData>((
  ref,
) async {
  final user = ref.watch(authStateProvider.select((s) => s.user));
  if (user == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  final range = ref.watch(reportRangeProvider);
  return ref
      .read(reportServiceProvider)
      .getSalesReport(user, startDate: range.startDate, endDate: range.endDate);
});

final profitReportProvider = FutureProvider.autoDispose<ProfitReportData>((
  ref,
) async {
  final user = ref.watch(authStateProvider.select((s) => s.user));
  if (user == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  final range = ref.watch(reportRangeProvider);
  return ref
      .read(reportServiceProvider)
      .getProfitReport(
        user,
        startDate: range.startDate,
        endDate: range.endDate,
      );
});

/// Sales & Profit Reports Screen for Owner & Admin (`REPORT-001`, `REPORT-002`, `REPORT-BR-003`).
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _tab = 'sales';

  Future<void> _pickCustomRange() async {
    final current = ref.read(reportRangeProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(
        start: DateFormatter.parseDate(current.startDate),
        end: DateFormatter.parseDate(current.endDate),
      ),
    );
    if (picked != null) {
      ref
          .read(reportRangeProvider.notifier)
          .setCustomRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final range = ref.watch(reportRangeProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.reports),
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: [
          IconButton(
            tooltip: 'Rentang Tanggal Kustom',
            onPressed: _pickCustomRange,
            icon: const Icon(Icons.date_range_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s12,
                AppSpacing.s16,
                AppSpacing.s8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSegmentedControl<String>(
                    selectedValue: _tab,
                    onChanged: (v) => setState(() => _tab = v),
                    options: const [
                      AppSegmentOption(
                        value: 'sales',
                        label: 'Penjualan',
                        icon: Icons.bar_chart_rounded,
                      ),
                      AppSegmentOption(
                        value: 'profit',
                        label: 'Keuntungan',
                        icon: Icons.trending_up_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    children: [
                      _RangeChip(
                        label: 'Hari Ini',
                        selected: range.preset == 'today',
                        onTap: () => ref
                            .read(reportRangeProvider.notifier)
                            .setPreset('today'),
                      ),
                      _RangeChip(
                        label: '7 Hari',
                        selected: range.preset == '7d',
                        onTap: () => ref
                            .read(reportRangeProvider.notifier)
                            .setPreset('7d'),
                      ),
                      _RangeChip(
                        label: '30 Hari',
                        selected: range.preset == '30d',
                        onTap: () => ref
                            .read(reportRangeProvider.notifier)
                            .setPreset('30d'),
                      ),
                      _RangeChip(
                        label: range.preset == 'custom'
                            ? '${DateFormatter.formatShortDayMonth(DateFormatter.parseDate(range.startDate))} - ${DateFormatter.formatShortDayMonth(DateFormatter.parseDate(range.endDate))}'
                            : 'Kustom',
                        selected: range.preset == 'custom',
                        onTap: _pickCustomRange,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: _tab == 'sales'
                  ? const _SalesReportTab()
                  : const _ProfitReportTab(),
            ),
          ],
        ),
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.primarySoft,
      backgroundColor: AppColors.surface,
      labelStyle: AppTypography.caption.copyWith(
        color: selected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      onSelected: (_) => onTap(),
    );
  }
}

class _SalesReportTab extends ConsumerWidget {
  const _SalesReportTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(salesReportProvider);
    return asyncData.when(
      loading: () =>
          const AppLoadingState(message: 'Menghitung laporan penjualan...'),
      error: (err, _) => AppErrorState(
        message: err is AppException
            ? err.message
            : 'Gagal memuat laporan penjualan.',
        onRetry: () => ref.invalidate(salesReportProvider),
      ),
      data: (report) => ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s8,
          AppSpacing.s16,
          AppSpacing.s24,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  title: 'Total Penjualan',
                  value: CurrencyFormatter.format(report.totalSales),
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _KpiTile(
                  title: 'Transaksi Selesai',
                  value: '${report.transactionCount}',
                  color: AppColors.infoForeground,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  title: 'Rata-rata Order',
                  value: CurrencyFormatter.format(report.averageOrderValue),
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _KpiTile(
                  title: 'Total Diskon',
                  value: CurrencyFormatter.format(report.totalDiscount),
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(title: 'Per Metode Pembayaran'),
          const SizedBox(height: AppSpacing.s12),
          if (report.byPaymentMethod.isEmpty)
            const AppCard(
              child: AppEmptyState(
                icon: Icons.bar_chart_rounded,
                title: 'Belum Ada Penjualan',
                description:
                    'Tidak ada transaksi selesai pada rentang tanggal ini.',
              ),
            )
          else
            AppCard(
              child: Column(
                children: report.byPaymentMethod.map((m) {
                  final label = switch (m.paymentMethod) {
                    AppConstants.paymentCash => 'Tunai',
                    AppConstants.paymentDebit => 'Debit',
                    AppConstants.paymentQris => 'QRIS',
                    _ => m.paymentMethod.toUpperCase(),
                  };
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.s8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$label (${m.transactionCount}x)',
                          style: AppTypography.body,
                        ),
                        Text(
                          CurrencyFormatter.format(m.totalAmount),
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfitReportTab extends ConsumerWidget {
  const _ProfitReportTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(profitReportProvider);
    return asyncData.when(
      loading: () =>
          const AppLoadingState(message: 'Menghitung laporan keuntungan...'),
      error: (err, _) => AppErrorState(
        message: err is AppException
            ? err.message
            : 'Gagal memuat laporan keuntungan.',
        onRetry: () => ref.invalidate(profitReportProvider),
      ),
      data: (report) => ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s8,
          AppSpacing.s16,
          AppSpacing.s24,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  title: 'Pendapatan',
                  value: CurrencyFormatter.format(report.totalRevenue),
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _KpiTile(
                  title: 'HPP / COGS',
                  value: CurrencyFormatter.format(report.totalCogs),
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  title: 'Laba Kotor',
                  value: CurrencyFormatter.format(report.grossProfit),
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: _KpiTile(
                  title: 'Margin Rata-rata',
                  value: '${report.marginPercent.toStringAsFixed(1)}%',
                  color: AppColors.infoForeground,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s24),
          const AppSectionHeader(
            title: 'Keuntungan per Produk',
            subtitle: 'Berdasarkan harga beli & jual historis transaksi',
          ),
          const SizedBox(height: AppSpacing.s12),
          if (report.items.isEmpty)
            const AppCard(
              child: AppEmptyState(
                icon: Icons.trending_up_rounded,
                title: 'Belum Ada Data Laba',
                description:
                    'Tidak ada transaksi selesai pada rentang tanggal ini.',
              ),
            )
          else
            ...report.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                child: AppCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                            const SizedBox(height: AppSpacing.s4),
                            Text(
                              '${item.quantitySold} terjual • Omzet ${CurrencyFormatter.format(item.revenue)}',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(item.grossProfit),
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                          Text('Laba', style: AppTypography.caption),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: AppRadius.dashboardCardRadius,
      showShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.s8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.sectionTitle.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
