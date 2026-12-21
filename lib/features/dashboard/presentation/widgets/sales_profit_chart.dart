import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/features/reports/data/report_models.dart';

/// Custom responsive 7-day sales & gross profit bar chart (`DASH-002`).
class SalesProfitChart extends StatefulWidget {
  const SalesProfitChart({super.key, required this.points});

  final List<SalesChartPoint> points;

  @override
  State<SalesProfitChart> createState() => _SalesProfitChartState();
}

class _SalesProfitChartState extends State<SalesProfitChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant SalesProfitChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.points.isEmpty) {
      _selectedIndex = null;
    } else if (_selectedIndex != null &&
        _selectedIndex! >= widget.points.length) {
      _selectedIndex = widget.points.length - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return const AppCard(
        borderRadius: AppRadius.dashboardCardRadius,
        child: AppEmptyState(
          icon: Icons.bar_chart_rounded,
          title: 'Belum Ada Data Grafik',
          description:
              'Tren penjualan 7 hari akan muncul setelah ada transaksi.',
        ),
      );
    }

    final maxValue = widget.points.fold<int>(
      0,
      (prev, item) => math.max(prev, math.max(item.sales, item.profit)),
    );
    final effectiveMax = maxValue <= 0 ? 1 : maxValue;
    final activePoint =
        widget.points[_selectedIndex ?? (widget.points.length - 1)];

    return AppCard(
      borderRadius: AppRadius.dashboardCardRadius,
      showShadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.s16,
            runSpacing: AppSpacing.s8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: AppSpacing.s12,
                runSpacing: AppSpacing.s4,
                children: [
                  _LegendDot(color: AppColors.primary, label: 'Penjualan'),
                  _LegendDot(color: AppColors.success, label: 'Laba Kotor'),
                ],
              ),
              Text(
                'Maks: ${CurrencyFormatter.formatCompact(maxValue)}',
                style: AppTypography.caption,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          SizedBox(
            height: 148,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List<Widget>.generate(widget.points.length, (index) {
                final point = widget.points[index];
                final isSelected =
                    (_selectedIndex ?? (widget.points.length - 1)) == index;
                final salesFraction = point.sales <= 0
                    ? 0.0
                    : (point.sales / effectiveMax).clamp(0.04, 1.0);
                final profitFraction = point.profit <= 0
                    ? 0.0
                    : (point.profit / effectiveMax).clamp(0.04, 1.0);

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() {
                        _selectedIndex = index;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.s4,
                        horizontal: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final maxBarHeight = constraints.maxHeight;
                                  return Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      _ChartBar(
                                        height: maxBarHeight * salesFraction,
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.primary.withValues(
                                                alpha: 0.72,
                                              ),
                                      ),
                                      const SizedBox(width: 3),
                                      _ChartBar(
                                        height: maxBarHeight * profitFraction,
                                        color: isSelected
                                            ? AppColors.success
                                            : AppColors.success.withValues(
                                                alpha: 0.72,
                                              ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s8),
                          Text(
                            point.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTypography.caption.copyWith(
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Container(
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: AppRadius.secondaryButtonRadius,
            ),
            child: Wrap(
              spacing: AppSpacing.s16,
              runSpacing: AppSpacing.s4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  'Tanggal ${activePoint.label}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Penjualan: ${CurrencyFormatter.format(activePoint.sales)}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Laba: ${CurrencyFormatter.format(activePoint.profit)}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartBar extends StatelessWidget {
  const _ChartBar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 9,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.s4),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}
