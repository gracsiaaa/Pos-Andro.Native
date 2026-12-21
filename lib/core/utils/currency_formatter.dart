import 'package:intl/intl.dart';

/// Indonesian Rupiah formatter operating strictly on whole integer amounts.
abstract final class CurrencyFormatter {
  static final NumberFormat _decimalFormat = NumberFormat('#,##0', 'en_US');

  /// Formats whole rupiah [amount] as `Rp125.000` or `-Rp125.000`.
  static String format(int amount, {bool withSpace = false}) {
    final isNegative = amount < 0;
    final absAmount = amount.abs();
    final grouped = _decimalFormat.format(absAmount).replaceAll(',', '.');
    final prefix = withSpace ? 'Rp ' : 'Rp';
    return isNegative ? '-$prefix$grouped' : '$prefix$grouped';
  }

  /// Compact Indonesian format for chart axes (e.g., `Rp1,5 jt`, `Rp250 rb`).
  static String formatCompact(int amount) {
    final absAmount = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (absAmount >= 1000000000) {
      return '$sign${_formatUnit(absAmount / 1000000000, 'M')}';
    }
    if (absAmount >= 1000000) {
      return '$sign${_formatUnit(absAmount / 1000000, 'jt')}';
    }
    if (absAmount >= 1000) {
      return '$sign${_formatUnit(absAmount / 1000, 'rb')}';
    }
    return format(amount);
  }

  static String _formatUnit(double value, String suffix) {
    final rounded = value >= 10
        ? value.round().toString()
        : value.toStringAsFixed(1).replaceAll('.0', '').replaceAll('.', ',');
    return 'Rp$rounded $suffix';
  }
}
