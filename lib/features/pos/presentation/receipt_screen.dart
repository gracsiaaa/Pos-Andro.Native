import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/pos/presentation/checkout_notifier.dart';

class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({super.key, required this.transactionId});

  final int transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).user;
    final detailAsync = ref.watch(transactionDetailProvider(transactionId));
    final canDashboard =
        user != null && AuthorizationService.canAccessDashboard(user);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Struk Digital')),
      body: SafeArea(
        child: detailAsync.when(
          loading: () =>
              const AppLoadingState(message: 'Memuat struk transaksi...'),
          error: (error, _) {
            final msg = error is AppException
                ? error.message
                : 'Gagal memuat detail struk transaksi.';
            return AppErrorState(
              message: msg,
              onRetry: () =>
                  ref.invalidate(transactionDetailProvider(transactionId)),
            );
          },
          data: (data) {
            final tx = data.transaction;
            final isCompleted = tx.status == AppConstants.statusCompleted;
            final methodLabel = switch (tx.paymentMethod) {
              AppConstants.paymentCash => 'Tunai',
              AppConstants.paymentDebit => 'Debit',
              AppConstants.paymentQris => 'QRIS',
              AppConstants.paymentCredit => 'Kredit',
              _ => tx.paymentMethod.toUpperCase(),
            };

            return SingleChildScrollView(
              padding: AppSpacing.screenPadding,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        borderRadius: AppRadius.dashboardCardRadius,
                        showShadow: true,
                        padding: const EdgeInsets.all(AppSpacing.s20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: isCompleted
                                      ? AppColors.successSoft
                                      : AppColors.errorSoft,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  isCompleted
                                      ? Icons.check_circle_rounded
                                      : Icons.cancel_rounded,
                                  color: isCompleted
                                      ? AppColors.success
                                      : AppColors.error,
                                  size: 30,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s12),
                            const Text(
                              AppConstants.appName,
                              textAlign: TextAlign.center,
                              style: AppTypography.sectionTitle,
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            const Text(
                              'Struk Pembayaran Digital (Offline)',
                              textAlign: TextAlign.center,
                              style: AppTypography.caption,
                            ),
                            const SizedBox(height: AppSpacing.s12),
                            Center(
                              child: AppBadge(
                                label: isCompleted
                                    ? 'Transaksi Selesai'
                                    : 'Dibatalkan (Void)',
                                variant: isCompleted
                                    ? AppBadgeVariant.success
                                    : AppBadgeVariant.error,
                              ),
                            ),
                            const Divider(
                              height: AppSpacing.s24,
                              color: AppColors.border,
                            ),
                            _ReceiptMetaRow(
                              label: 'No. Invoice',
                              value: tx.invoiceNumber,
                              bold: true,
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            _ReceiptMetaRow(
                              label: 'Waktu',
                              value: DateFormatter.formatIsoDateTime(
                                tx.createdAt,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            _ReceiptMetaRow(
                              label: 'Kasir',
                              value: tx.userName ?? '-',
                            ),
                            const Divider(
                              height: AppSpacing.s24,
                              color: AppColors.border,
                            ),
                            Text(
                              'Rincian Item',
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            for (final line in data.details) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.s8,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            line.productName,
                                            style: AppTypography.body.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            '${line.quantity} x ${CurrencyFormatter.format(line.unitPrice)}',
                                            style: AppTypography.caption,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.s12),
                                    Text(
                                      CurrencyFormatter.format(line.subtotal),
                                      style: AppTypography.body.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const Divider(
                              height: AppSpacing.s20,
                              color: AppColors.border,
                            ),
                            _ReceiptMetaRow(
                              label: 'Subtotal',
                              value: CurrencyFormatter.format(tx.subtotal),
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            _ReceiptMetaRow(
                              label: 'Diskon',
                              value: CurrencyFormatter.format(tx.discount),
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            _ReceiptMetaRow(
                              label: 'Pajak',
                              value: CurrencyFormatter.format(tx.tax),
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            _ReceiptMetaRow(
                              label: 'Total',
                              value: CurrencyFormatter.format(tx.total),
                              bold: true,
                              highlight: true,
                            ),
                            const Divider(
                              height: AppSpacing.s20,
                              color: AppColors.border,
                            ),
                            _ReceiptMetaRow(
                              label: 'Metode Bayar',
                              value: methodLabel,
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            _ReceiptMetaRow(
                              label: 'Dibayar',
                              value: CurrencyFormatter.format(tx.paidAmount),
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            _ReceiptMetaRow(
                              label: 'Kembalian',
                              value: CurrencyFormatter.format(tx.changeAmount),
                              bold: true,
                            ),
                            if (tx.note != null && tx.note!.isNotEmpty) ...[
                              const Divider(
                                height: AppSpacing.s20,
                                color: AppColors.border,
                              ),
                              Text(
                                'Catatan: ${tx.note}',
                                style: AppTypography.caption,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s20),
                      AppButton(
                        label: 'Transaksi Baru',
                        leadingIcon: Icons.add_shopping_cart_rounded,
                        onPressed: () => context.go(AppRoutes.pos),
                      ),
                      if (canDashboard) ...[
                        const SizedBox(height: AppSpacing.s12),
                        AppButton(
                          label: 'Buka Dashboard',
                          leadingIcon: Icons.dashboard_outlined,
                          variant: AppButtonVariant.outline,
                          onPressed: () => context.go(AppRoutes.dashboard),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ReceiptMetaRow extends StatelessWidget {
  const _ReceiptMetaRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool bold;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: bold
                ? AppTypography.body.copyWith(fontWeight: FontWeight.w600)
                : AppTypography.bodySecondary,
          ),
        ),
        const SizedBox(width: AppSpacing.s8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: (highlight ? AppTypography.cardTitle : AppTypography.body)
                .copyWith(
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: highlight ? AppColors.primary : AppColors.textPrimary,
                ),
          ),
        ),
      ],
    );
  }
}
