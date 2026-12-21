/// Indonesian date & ISO-8601 date/timestamp formatters without external locale init risk.
abstract final class DateFormatter {
  static const List<String> _monthsShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _monthsFull = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _weekdays = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  /// Formats [dateTime] as `YYYY-MM-DD`.
  static String toIsoDate(DateTime dateTime) {
    final y = dateTime.year.toString().padLeft(4, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final d = dateTime.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Formats [dateTime] as `YYYYMMDD` for invoice prefix `INV-yyyyMMdd-0001`.
  static String toCompactDate(DateTime dateTime) {
    final y = dateTime.year.toString().padLeft(4, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final d = dateTime.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  /// Formats [dateTime] as `YYYY-MM-DDTHH:MM:SS`.
  static String toIsoTimestamp(DateTime dateTime) {
    final date = toIsoDate(dateTime);
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    final ss = dateTime.second.toString().padLeft(2, '0');
    return '${date}T$hh:$mm:$ss';
  }

  /// Parses `YYYY-MM-DD` or ISO timestamp safely in local calendar components.
  static DateTime parseDate(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) {
      return parsed;
    }
    throw FormatException('Format tanggal tidak valid: $raw');
  }

  /// Formats as `21 Des 2026` or `21 Desember 2026`.
  static String formatDate(DateTime dateTime, {bool fullMonth = false}) {
    final months = fullMonth ? _monthsFull : _monthsShort;
    return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year}';
  }

  /// Formats as `Senin, 21 Des 2026`.
  static String formatFullDayDate(DateTime dateTime) {
    final dayName = _weekdays[dateTime.weekday - 1];
    return '$dayName, ${formatDate(dateTime)}';
  }

  /// Formats as `21 Des` (compact chart axis label).
  static String formatShortDayMonth(DateTime dateTime) {
    return '${dateTime.day} ${_monthsShort[dateTime.month - 1]}';
  }

  /// Formats ISO timestamp or [DateTime] as `21 Des 2026, 14:30`.
  static String formatDateTime(DateTime dateTime) {
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    return '${formatDate(dateTime)}, $hh:$mm';
  }

  static String formatIsoDateTime(String isoString) {
    final dt = parseDate(isoString);
    return formatDateTime(dt);
  }

  /// Returns Bahasa Indonesia time-of-day greeting (`Selamat Pagi/Siang/Sore/Malam`).
  static String greetingForHour(int hour) {
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }
}
