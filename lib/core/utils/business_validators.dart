import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';

/// Shared form and service-boundary validation helpers.
abstract final class BusinessValidators {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  static String? validateLoginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }
    return null;
  }

  static String? validateNewPassword(String? value) {
    if (value == null || value.length < 8) {
      return 'Kata sandi minimal 8 karakter.';
    }
    return null;
  }

  static String requireNonEmpty(String value, String fieldLabel) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ValidationException('$fieldLabel wajib diisi.');
    }
    return trimmed;
  }

  static void requireNonNegativeMoney(int amount, String fieldLabel) {
    if (amount < 0) {
      throw ValidationException('$fieldLabel tidak boleh bernilai negatif.');
    }
  }

  static void requirePositiveCashAmount(int amount) {
    if (amount <= 0) {
      throw const ValidationException(
        'Nominal kas harus lebih besar dari nol.',
      );
    }
  }

  static void requirePositiveQuantity(int quantity) {
    if (quantity <= 0) {
      throw const ValidationException('Kuantitas item minimal 1.');
    }
  }

  static void requireDiscountWithinLimit(
    int discount,
    int maxEligible,
    String fieldLabel,
  ) {
    requireNonNegativeMoney(discount, fieldLabel);
    if (discount > maxEligible) {
      throw ValidationException(
        '$fieldLabel tidak boleh melebihi nilai $maxEligible.',
      );
    }
  }

  static void requireValidPaymentMethod(
    String paymentMethod, {
    bool mobileUiOnly = false,
  }) {
    final allowed = mobileUiOnly
        ? AppConstants.mobileUiPaymentMethods
        : AppConstants.allPaymentMethods;
    if (!allowed.contains(paymentMethod)) {
      throw ValidationException(
        'Metode pembayaran "$paymentMethod" tidak didukung.',
      );
    }
  }
}
