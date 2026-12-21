import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_notifier.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';
import 'package:pos_andro/features/products/presentation/inventory_providers.dart';
import 'package:pos_andro/features/transactions/data/transaction_models.dart';

class CheckoutState {
  const CheckoutState({
    this.paymentMethod = AppConstants.paymentCash,
    this.paidAmount = 0,
    this.note = '',
    this.isProcessing = false,
    required this.checkoutKey,
    this.cartFingerprint = '',
    this.errorMessage,
  });

  final String paymentMethod;
  final int paidAmount;
  final String note;
  final bool isProcessing;
  final String checkoutKey;
  final String cartFingerprint;
  final String? errorMessage;

  CheckoutState copyWith({
    String? paymentMethod,
    int? paidAmount,
    String? note,
    bool? isProcessing,
    String? checkoutKey,
    String? cartFingerprint,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CheckoutState(
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paidAmount: paidAmount ?? this.paidAmount,
      note: note ?? this.note,
      isProcessing: isProcessing ?? this.isProcessing,
      checkoutKey: checkoutKey ?? this.checkoutKey,
      cartFingerprint: cartFingerprint ?? this.cartFingerprint,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CheckoutNotifier extends Notifier<CheckoutState> {
  int _keyCounter = 0;

  String _nextKey() {
    _keyCounter++;
    return 'chk_${DateTime.now().microsecondsSinceEpoch}_$_keyCounter';
  }

  @override
  CheckoutState build() {
    final fingerprint = ref.watch(
      cartProvider.select((cart) => cart.fingerprint),
    );
    return CheckoutState(checkoutKey: _nextKey(), cartFingerprint: fingerprint);
  }

  void setPaymentMethod(String method, int totalTagihan) {
    if (state.isProcessing) return;
    if (method == state.paymentMethod) return;
    if (method == AppConstants.paymentCash) {
      state = state.copyWith(
        paymentMethod: method,
        paidAmount: 0,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        paymentMethod: method,
        paidAmount: totalTagihan,
        clearError: true,
      );
    }
  }

  void setPaidAmount(int amount) {
    if (state.isProcessing) return;
    state = state.copyWith(paidAmount: amount, clearError: true);
  }

  void setNote(String note) {
    if (state.isProcessing) return;
    state = state.copyWith(note: note, clearError: true);
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  /// Executes atomic checkout with idempotency key (`DEC-020`, `MOB-BR-006`).
  Future<TransactionWithDetails?> submitCheckout() async {
    if (state.isProcessing) {
      return null;
    }

    final user = ref.read(authStateProvider).user;
    final cart = ref.read(cartProvider);
    if (user == null) {
      state = state.copyWith(errorMessage: 'Sesi pengguna tidak aktif.');
      return null;
    }
    if (cart.isEmpty) {
      state = state.copyWith(errorMessage: 'Keranjang belanja masih kosong.');
      return null;
    }

    final effectivePaidAmount = state.paymentMethod == AppConstants.paymentCash
        ? state.paidAmount
        : cart.total;
    final currentKey = state.checkoutKey;

    state = state.copyWith(isProcessing: true, clearError: true);

    try {
      final result = await ref
          .read(transactionServiceProvider)
          .processTransaction(
            user,
            items: cart.items
                .map(
                  (e) => CheckoutItemInput(
                    productId: e.product.id,
                    quantity: e.quantity,
                    expectedUnitPrice: e.product.sellingPrice,
                  ),
                )
                .toList(growable: false),
            paidAmount: effectivePaidAmount,
            paymentMethod: state.paymentMethod,
            discount: 0,
            tax: 0,
            note: state.note,
            checkoutKey: currentKey,
            enforceMobileUiMethods: true,
          );

      // Clear cart and refresh dependent sales/inventory providers.
      ref.read(cartProvider.notifier).clear();
      ref.invalidate(posCatalogProvider);
      ref.invalidate(productsListProvider);
      ref.invalidate(stockMovementsProvider);
      ref.invalidate(dashboardProvider);

      state = CheckoutState(checkoutKey: _nextKey());
      return result;
    } on AppException catch (e) {
      state = state.copyWith(isProcessing: false, errorMessage: e.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: 'Terjadi kesalahan saat memproses pembayaran.',
      );
      return null;
    }
  }
}

final checkoutProvider = NotifierProvider<CheckoutNotifier, CheckoutState>(
  CheckoutNotifier.new,
);

final transactionDetailProvider = FutureProvider.autoDispose
    .family<TransactionWithDetails, int>((ref, transactionId) async {
      final user = ref.watch(authStateProvider.select((s) => s.user));
      if (user == null) {
        throw const AuthenticationException('Sesi tidak aktif.');
      }
      return ref
          .read(transactionServiceProvider)
          .getTransactionDetail(user, transactionId);
    });
