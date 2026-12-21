import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_bottom_sheet.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_segmented_control.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_notifier.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';
import 'package:pos_andro/features/transactions/data/transaction_models.dart';

class TransactionFilterState {
  const TransactionFilterState({this.date, this.status = 'all'});

  final String? date;
  final String status; // 'all', 'completed', 'voided'

  TransactionFilterState copyWith({
    String? date,
    bool clearDate = false,
    String? status,
  }) {
    return TransactionFilterState(
      date: clearDate ? null : (date ?? this.date),
      status: status ?? this.status,
    );
  }
}

class TransactionFilterNotifier extends Notifier<TransactionFilterState> {
  @override
  TransactionFilterState build() {
    ref.watch(authStateProvider.select((s) => s.user?.id));
    return const TransactionFilterState();
  }

  void setDate(String? date) {
    state = date == null
        ? state.copyWith(clearDate: true)
        : state.copyWith(date: date);
  }

  void setStatus(String status) {
    state = state.copyWith(status: status);
  }
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterNotifier, TransactionFilterState>(
      TransactionFilterNotifier.new,
    );

final transactionsHistoryProvider =
    FutureProvider.autoDispose<List<TransactionModel>>((ref) async {
      final user = ref.watch(authStateProvider.select((s) => s.user));
      if (user == null) {
        throw const AuthenticationException('Sesi tidak aktif.');
      }
      final filter = ref.watch(transactionFilterProvider);
      return ref
          .read(transactionServiceProvider)
          .getHistory(
            user,
            date: filter.date,
            status: filter.status == 'all' ? null : filter.status,
            limit: 100,
          );
    });

/// Transaction History & Admin Void Screen (`TRX-001`, `TRX-002`, `DEC-015`).
class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final currentFilter = ref.read(transactionFilterProvider);
    final initial = currentFilter.date != null
        ? DateFormatter.parseDate(currentFilter.date!)
        : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      ref
          .read(transactionFilterProvider.notifier)
          .setDate(DateFormatter.toIsoDate(picked));
    }
  }

  Future<void> _openDetail(
    BuildContext context,
    WidgetRef ref,
    TransactionModel tx,
  ) async {
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    try {
      final detail = await ref
          .read(transactionServiceProvider)
          .getTransactionDetail(user, tx.id);
      if (!context.mounted) return;
      await AppBottomSheet.show<void>(
        context,
        title: detail.transaction.invoiceNumber,
        builder: (sheetContext) => _TransactionDetailSheet(detail: detail),
      );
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
    final user = ref.watch(authStateProvider).user;
    final filter = ref.watch(transactionFilterProvider);
    final historyAsync = ref.watch(transactionsHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.transactions),
      appBar: AppBar(
        title: Text(
          user != null && user.isCashier
              ? 'Transaksi Saya'
              : 'Riwayat Transaksi',
        ),
        actions: [
          IconButton(
            tooltip: 'Filter Tanggal',
            onPressed: () => _pickDate(context, ref),
            icon: const Icon(Icons.calendar_today_outlined),
          ),
          if (filter.date != null)
            IconButton(
              tooltip: 'Hapus Filter Tanggal',
              onPressed: () =>
                  ref.read(transactionFilterProvider.notifier).setDate(null),
              icon: const Icon(Icons.event_busy_outlined),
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
                    selectedValue: filter.status,
                    onChanged: (val) => ref
                        .read(transactionFilterProvider.notifier)
                        .setStatus(val),
                    options: const [
                      AppSegmentOption(value: 'all', label: 'Semua'),
                      AppSegmentOption(
                        value: AppConstants.statusCompleted,
                        label: 'Selesai',
                      ),
                      AppSegmentOption(
                        value: AppConstants.statusVoided,
                        label: 'Void',
                      ),
                    ],
                  ),
                  if (filter.date != null) ...[
                    const SizedBox(height: AppSpacing.s8),
                    Row(
                      children: [
                        AppBadge(
                          label:
                              'Tanggal: ${DateFormatter.formatDate(DateFormatter.parseDate(filter.date!))}',
                          variant: AppBadgeVariant.information,
                          icon: Icons.calendar_today_outlined,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: historyAsync.when(
                loading: () => const AppLoadingState(
                  message: 'Memuat riwayat transaksi...',
                ),
                error: (err, _) => AppErrorState(
                  message: err is AppException
                      ? err.message
                      : 'Gagal memuat riwayat transaksi.',
                  onRetry: () => ref.invalidate(transactionsHistoryProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const AppEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Belum Ada Transaksi',
                      description:
                          'Tidak ditemukan transaksi pada filter yang dipilih.',
                    );
                  }
                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async =>
                        ref.invalidate(transactionsHistoryProvider),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.s16,
                        AppSpacing.s8,
                        AppSpacing.s16,
                        AppSpacing.s24,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.s12),
                      itemBuilder: (context, index) {
                        final tx = items[index];
                        final methodLabel = _paymentLabel(tx.paymentMethod);
                        return AppCard(
                          showShadow: true,
                          onTap: () => _openDetail(context, ref, tx),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.invoiceNumber,
                                      style: AppTypography.cardTitle,
                                    ),
                                    const SizedBox(height: AppSpacing.s4),
                                    Text(
                                      '${tx.userName ?? '-'} • $methodLabel',
                                      style: AppTypography.caption,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      DateFormatter.formatIsoDateTime(
                                        tx.createdAt,
                                      ),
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
                                    CurrencyFormatter.format(tx.total),
                                    style: AppTypography.productPrice,
                                  ),
                                  const SizedBox(height: AppSpacing.s4),
                                  AppBadge(
                                    label: tx.isCompleted ? 'Selesai' : 'Void',
                                    variant: tx.isCompleted
                                        ? AppBadgeVariant.success
                                        : AppBadgeVariant.error,
                                  ),
                                ],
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
          ],
        ),
      ),
    );
  }
}

class _TransactionDetailSheet extends ConsumerStatefulWidget {
  const _TransactionDetailSheet({required this.detail});

  final TransactionWithDetails detail;

  @override
  ConsumerState<_TransactionDetailSheet> createState() =>
      _TransactionDetailSheetState();
}

class _TransactionDetailSheetState
    extends ConsumerState<_TransactionDetailSheet> {
  bool _isVoiding = false;

  Future<void> _handleVoid() async {
    if (_isVoiding) return;
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    final confirmed = await AppDialog.show(
      context,
      title: 'Batalkan (Void) Transaksi?',
      description: 'Stok produk akan dikembalikan dan kas tunai (jika tunai) akan dibalikkan. Tindakan ini tidak dapat dibatalkan.',
      icon: Icons.warning_amber_rounded,
      cancelLabel: 'Batal',
      confirmLabel: 'Ya, Void Transaksi',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isVoiding = true);
    try {
      await ref
          .read(transactionServiceProvider)
          .voidTransaction(user, widget.detail.transaction.id);
      ref.invalidate(transactionsHistoryProvider);
      ref.invalidate(dashboardProvider);
      ref.invalidate(posCatalogProvider);
      if (mounted) {
        Navigator.of(context).pop();
        AppSnackbar.show(
          context,
          message:
              'Transaksi ${widget.detail.transaction.invoiceNumber} berhasil di-void.',
          type: AppSnackbarType.success,
        );
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _isVoiding = false);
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
    final tx = widget.detail.transaction;
    final user = ref.watch(authStateProvider).user;
    final canVoid =
        user != null &&
        AuthorizationService.canVoidTransaction(user) &&
        tx.isCompleted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              DateFormatter.formatIsoDateTime(tx.createdAt),
              style: AppTypography.caption,
            ),
            AppBadge(
              label: tx.isCompleted ? 'Selesai' : 'Void',
              variant: tx.isCompleted
                  ? AppBadgeVariant.success
                  : AppBadgeVariant.error,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        Text(
          'Kasir: ${tx.userName ?? '-'} • Metode: ${_paymentLabel(tx.paymentMethod)}',
          style: AppTypography.bodySecondary,
        ),
        const SizedBox(height: AppSpacing.s16),
        const Divider(),
        const SizedBox(height: AppSpacing.s12),
        ...widget.detail.details.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${item.quantity} x ${CurrencyFormatter.format(item.unitPrice)}',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  CurrencyFormatter.format(item.subtotal),
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(),
        const SizedBox(height: AppSpacing.s12),
        _SummaryRow('Total', CurrencyFormatter.format(tx.total), isBold: true),
        const SizedBox(height: AppSpacing.s4),
        _SummaryRow('Dibayar', CurrencyFormatter.format(tx.paidAmount)),
        const SizedBox(height: AppSpacing.s4),
        _SummaryRow('Kembalian', CurrencyFormatter.format(tx.changeAmount)),
        const SizedBox(height: AppSpacing.s20),
        AppButton(
          label: 'Lihat Struk Digital',
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.receipt_outlined,
          onPressed: () {
            Navigator.of(context).pop();
            context.push(AppRoutes.receiptPath(tx.id));
          },
        ),
        if (canVoid) ...[
          const SizedBox(height: AppSpacing.s12),
          AppButton(
            label: 'Batalkan Transaksi (Void)',
            variant: AppButtonVariant.danger,
            leadingIcon: Icons.block_rounded,
            isLoading: _isVoiding,
            onPressed: _handleVoid,
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.isBold = false});

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? AppTypography.cardTitle
        : AppTypography.bodySecondary;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style.copyWith(color: AppColors.textPrimary)),
      ],
    );
  }
}

String _paymentLabel(String method) {
  return switch (method) {
    AppConstants.paymentCash => 'Tunai',
    AppConstants.paymentDebit => 'Debit',
    AppConstants.paymentQris => 'QRIS',
    _ => method.toUpperCase(),
  };
}
