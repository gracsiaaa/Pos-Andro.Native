import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_segmented_control.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';
import 'package:pos_andro/features/pos/presentation/checkout_notifier.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final TextEditingController _paidController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _navigatedToReceipt = false;

  @override
  void initState() {
    super.initState();
    final payment = ref.read(checkoutProvider);
    if (payment.paidAmount > 0) {
      _paidController.text = payment.paidAmount.toString();
    }
    _noteController.text = payment.note;
  }

  @override
  void dispose() {
    _paidController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _applyCashAmount(int amount) {
    _paidController.text = '$amount';
    _paidController.selection = TextSelection.collapsed(
      offset: _paidController.text.length,
    );
    ref.read(checkoutProvider.notifier).setPaidAmount(amount);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final result = await ref.read(checkoutProvider.notifier).submitCheckout();
    if (!mounted) return;

    if (result != null) {
      _navigatedToReceipt = true;
      context.go(AppRoutes.receiptPath(result.transaction.id));
    } else {
      final err = ref.read(checkoutProvider).errorMessage;
      if (err != null && err.isNotEmpty) {
        AppSnackbar.show(context, message: err, type: AppSnackbarType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final state = ref.watch(checkoutProvider);

    if (cart.isEmpty && !_navigatedToReceipt) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Pembayaran')),
        body: SafeArea(
          child: AppEmptyState(
            icon: Icons.shopping_cart_outlined,
            title: 'Tidak Ada Item untuk Dibayar',
            description: 'Keranjang belanja kosong. Tambahkan produk dari katalog POS terlebih dahulu.',
            actionLabel: 'Kembali ke POS',
            onAction: () => context.go(AppRoutes.pos),
          ),
        ),
      );
    }

    final total = cart.total;
    final isCash = state.paymentMethod == AppConstants.paymentCash;
    final effectivePaid = isCash ? state.paidAmount : total;
    final change = effectivePaid - total;
    final canPay = !state.isProcessing && total > 0 && effectivePaid >= total;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Pembayaran')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                borderRadius: AppRadius.dashboardCardRadius,
                showShadow: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Tagihan (${cart.totalItems} item)',
                      style: AppTypography.bodySecondary,
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.format(total),
                        style: AppTypography.paymentTotal.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      'Subtotal ${CurrencyFormatter.format(cart.subtotal)} • Diskon Rp0 • Pajak Rp0',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              AppCard(
                showShadow: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Metode Pembayaran',
                      style: AppTypography.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    AppSegmentedControl<String>(
                      options: const [
                        AppSegmentOption(
                          value: AppConstants.paymentCash,
                          label: 'Tunai',
                          icon: Icons.payments_outlined,
                        ),
                        AppSegmentOption(
                          value: AppConstants.paymentDebit,
                          label: 'Debit',
                          icon: Icons.credit_card_outlined,
                        ),
                        AppSegmentOption(
                          value: AppConstants.paymentQris,
                          label: 'QRIS',
                          icon: Icons.qr_code_2_rounded,
                        ),
                      ],
                      selectedValue: state.paymentMethod,
                      onChanged: (method) {
                        if (state.isProcessing ||
                            method == state.paymentMethod) {
                          return;
                        }
                        ref
                            .read(checkoutProvider.notifier)
                            .setPaymentMethod(method, total);
                        if (method != AppConstants.paymentCash) {
                          _paidController.text = '$total';
                        } else {
                          _paidController.clear();
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      'Pencatatan metode pembayaran offline (tanpa integrasi payment gateway).',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              if (isCash) ...[
                AppCard(
                  showShadow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Nominal Tunai Diterima',
                        style: AppTypography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s8,
                        children: [
                          _QuickAmountChip(
                            label: 'Uang Pas',
                            selected: state.paidAmount == total,
                            onTap: () => _applyCashAmount(total),
                          ),
                          _QuickAmountChip(
                            label: 'Rp20.000',
                            selected: state.paidAmount == 20000,
                            onTap: () => _applyCashAmount(20000),
                          ),
                          _QuickAmountChip(
                            label: 'Rp50.000',
                            selected: state.paidAmount == 50000,
                            onTap: () => _applyCashAmount(50000),
                          ),
                          _QuickAmountChip(
                            label: 'Rp100.000',
                            selected: state.paidAmount == 100000,
                            onTap: () => _applyCashAmount(100000),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      AppTextField(
                        label: 'Nominal Bayar (Rp)',
                        hintText: 'Masukkan jumlah uang tunai',
                        controller: _paidController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        prefixIcon: Icons.money_rounded,
                        enabled: !state.isProcessing,
                        onChanged: (raw) {
                          final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
                          if (digits != raw) {
                            _paidController.value = TextEditingValue(
                              text: digits,
                              selection: TextSelection.collapsed(
                                offset: digits.length,
                              ),
                            );
                          }
                          final parsed = int.tryParse(digits) ?? 0;
                          ref
                              .read(checkoutProvider.notifier)
                              .setPaidAmount(parsed);
                        },
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      _ChangeStatusBox(
                        paidAmount: state.paidAmount,
                        total: total,
                        change: change,
                      ),
                    ],
                  ),
                ),
              ] else ...[
                AppCard(
                  showShadow: true,
                  backgroundColor: AppColors.secondarySurface,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pembayaran ${state.paymentMethod == AppConstants.paymentDebit ? 'Kartu Debit' : 'QRIS'}',
                        style: AppTypography.cardTitle,
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Nominal Dibayar (Pas)',
                              style: AppTypography.bodySecondary,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(total),
                            style: AppTypography.cardTitle.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Kembalian',
                              style: AppTypography.bodySecondary,
                            ),
                          ),
                          Text('Rp0', style: AppTypography.body),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.s16),
              AppCard(
                showShadow: true,
                child: AppTextField(
                  label: 'Catatan Transaksi (Opsional)',
                  hintText: 'Contoh: Bungkus terpisah',
                  controller: _noteController,
                  enabled: !state.isProcessing,
                  maxLines: 2,
                  onChanged: (val) =>
                      ref.read(checkoutProvider.notifier).setNote(val),
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              AppButton(
                label: 'Proses Pembayaran',
                leadingIcon: Icons.check_circle_outline_rounded,
                isLoading: state.isProcessing,
                onPressed: canPay ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAmountChip extends StatelessWidget {
  const _QuickAmountChip({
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
      onSelected: (_) => onTap(),
    );
  }
}

class _ChangeStatusBox extends StatelessWidget {
  const _ChangeStatusBox({
    required this.paidAmount,
    required this.total,
    required this.change,
  });

  final int paidAmount;
  final int total;
  final int change;

  @override
  Widget build(BuildContext context) {
    final isEnough = paidAmount >= total;
    final bgColor = isEnough ? AppColors.successSoft : AppColors.errorSoft;
    final fgColor = isEnough ? AppColors.success : AppColors.error;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.secondaryButtonRadius,
      ),
      child: Row(
        children: [
          Icon(
            isEnough
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            color: fgColor,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              isEnough
                  ? 'Kembalian: ${CurrencyFormatter.format(change)}'
                  : 'Pembayaran kurang ${CurrencyFormatter.format(total - paidAmount)}',
              style: AppTypography.body.copyWith(
                color: fgColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
