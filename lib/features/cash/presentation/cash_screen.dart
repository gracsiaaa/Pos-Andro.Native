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
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_bottom_sheet.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_nav_drawer.dart';
import 'package:pos_andro/core/widgets/app_section_header.dart';
import 'package:pos_andro/core/widgets/app_segmented_control.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/cash/domain/cash_service.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_notifier.dart';

class CashDateNotifier extends Notifier<String> {
  @override
  String build() => DateFormatter.toIsoDate(DateTime.now());

  void setDate(String isoDate) => state = isoDate;
}

final cashSelectedDateProvider = NotifierProvider<CashDateNotifier, String>(
  CashDateNotifier.new,
);

final dailyCashProvider = FutureProvider.autoDispose<DailyCashOverview>((
  ref,
) async {
  final user = ref.watch(authStateProvider.select((s) => s.user));
  if (user == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  final date = ref.watch(cashSelectedDateProvider);
  return ref.read(cashServiceProvider).getDailyCash(user, date: date);
});

/// Cash Management Screen for Owner & Admin (`CASH-001`, `DEC-015`).
class CashScreen extends ConsumerWidget {
  const CashScreen({super.key});

  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final current = DateFormatter.parseDate(ref.read(cashSelectedDateProvider));
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      ref
          .read(cashSelectedDateProvider.notifier)
          .setDate(DateFormatter.toIsoDate(picked));
    }
  }

  Future<void> _openManualEntrySheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final saved = await AppBottomSheet.show<bool>(
      context,
      title: 'Catat Arus Kas Manual',
      builder: (_) => const _ManualCashForm(),
    );
    if (saved == true) {
      ref.invalidate(dailyCashProvider);
      ref.invalidate(dashboardProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(cashSelectedDateProvider);
    final cashAsync = ref.watch(dailyCashProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppNavDrawer(currentRoute: AppRoutes.cash),
      appBar: AppBar(
        title: const Text('Manajemen Kas'),
        actions: [
          IconButton(
            tooltip: 'Pilih Tanggal',
            onPressed: () => _pickDate(context, ref),
            icon: const Icon(Icons.calendar_today_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: () => _openManualEntrySheet(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Catat Kas'),
      ),
      body: SafeArea(
        child: cashAsync.when(
          loading: () => const AppLoadingState(message: 'Memuat data kas...'),
          error: (err, _) => AppErrorState(
            message: err is AppException
                ? err.message
                : 'Gagal memuat data kas.',
            onRetry: () => ref.invalidate(dailyCashProvider),
          ),
          data: (overview) => RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async => ref.invalidate(dailyCashProvider),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s12,
                AppSpacing.s16,
                88,
              ),
              children: [
                AppCard(
                  borderRadius: AppRadius.dashboardCardRadius,
                  showShadow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saldo Kas • ${DateFormatter.formatDate(DateFormatter.parseDate(selectedDate))}',
                        style: AppTypography.caption,
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.format(overview.summary.balance),
                          style: AppTypography.paymentTotal,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      Row(
                        children: [
                          Expanded(
                            child: _CashStatPill(
                              label: 'Kas Masuk',
                              value: CurrencyFormatter.format(
                                overview.summary.cashIn,
                              ),
                              color: AppColors.success,
                              bgColor: AppColors.successSoft,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: _CashStatPill(
                              label: 'Kas Keluar',
                              value: CurrencyFormatter.format(
                                overview.summary.cashOut,
                              ),
                              color: AppColors.error,
                              bgColor: AppColors.errorSoft,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                AppSectionHeader(
                  title: 'Riwayat Arus Kas',
                  subtitle:
                      '${overview.entries.length} catatan pada tanggal ini',
                ),
                const SizedBox(height: AppSpacing.s12),
                if (overview.entries.isEmpty)
                  const AppCard(
                    child: AppEmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Belum Ada Arus Kas',
                      description: 'Belum ada catatan kas masuk atau keluar pada tanggal ini.',
                    ),
                  )
                else
                  ...overview.entries.map(
                    (entry) => Padding(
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
                                    entry.description,
                                    style: AppTypography.body.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.s4),
                                  Text(
                                    '${entry.userName ?? '-'} • ${DateFormatter.formatIsoDateTime(entry.createdAt)}',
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
                                  '${entry.isCashIn ? '+' : '-'}${CurrencyFormatter.format(entry.amount)}',
                                  style: AppTypography.body.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: entry.isCashIn
                                        ? AppColors.success
                                        : AppColors.error,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.s4),
                                AppBadge(
                                  label: entry.isCashIn ? 'Masuk' : 'Keluar',
                                  variant: entry.isCashIn
                                      ? AppBadgeVariant.success
                                      : AppBadgeVariant.error,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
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

class _CashStatPill extends StatelessWidget {
  const _CashStatPill({
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.secondaryButtonRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption.copyWith(color: color)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.cardTitle.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualCashForm extends ConsumerStatefulWidget {
  const _ManualCashForm();

  @override
  ConsumerState<_ManualCashForm> createState() => _ManualCashFormState();
}

class _ManualCashFormState extends ConsumerState<_ManualCashForm> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _type = AppConstants.cashIn;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false) || _isSaving) return;
    final user = ref.read(authStateProvider).user;
    if (user == null) return;

    final amount = int.tryParse(_amountCtrl.text.replaceAll('.', '').trim());
    if (amount == null || amount <= 0) {
      AppSnackbar.show(
        context,
        message: 'Nominal kas harus berupa angka lebih dari nol.',
        type: AppSnackbarType.error,
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref
          .read(cashServiceProvider)
          .recordManualEntry(
            user,
            type: _type,
            amount: amount,
            description: _descCtrl.text,
            date: ref.read(cashSelectedDateProvider),
          );
      if (mounted) {
        Navigator.of(context).pop(true);
        AppSnackbar.show(
          context,
          message: 'Catatan kas berhasil disimpan.',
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
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppSegmentedControl<String>(
            selectedValue: _type,
            onChanged: (v) => setState(() => _type = v),
            options: const [
              AppSegmentOption(
                value: AppConstants.cashIn,
                label: 'Kas Masuk',
                icon: Icons.arrow_downward_rounded,
              ),
              AppSegmentOption(
                value: AppConstants.cashOut,
                label: 'Kas Keluar',
                icon: Icons.arrow_upward_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          AppTextField(
            controller: _amountCtrl,
            label: 'Nominal (Rp)',
            hintText: 'Contoh: 50000',
            prefixIcon: Icons.payments_outlined,
            keyboardType: TextInputType.number,
            validator: (v) {
              final parsed = int.tryParse((v ?? '').replaceAll('.', '').trim());
              if (parsed == null || parsed <= 0) {
                return 'Masukkan nominal bulat lebih dari 0.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.s16),
          AppTextField(
            controller: _descCtrl,
            label: 'Keterangan',
            hintText: 'Contoh: Modal awal kasir / beli plastik',
            prefixIcon: Icons.notes_rounded,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Keterangan wajib diisi.'
                : null,
          ),
          const SizedBox(height: AppSpacing.s20),
          AppButton(
            label: 'Simpan Catatan Kas',
            isLoading: _isSaving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
