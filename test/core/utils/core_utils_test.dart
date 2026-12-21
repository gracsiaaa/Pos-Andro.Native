import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
import 'package:pos_andro/core/utils/currency_formatter.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/core/utils/password_hasher.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats positive, zero, negative, and large integer rupiah', () {
      expect(CurrencyFormatter.format(0), 'Rp0');
      expect(CurrencyFormatter.format(3500), 'Rp3.500');
      expect(CurrencyFormatter.format(125000, withSpace: true), 'Rp 125.000');
      expect(CurrencyFormatter.format(-50000), '-Rp50.000');
      expect(CurrencyFormatter.format(999999999), 'Rp999.999.999');
    });

    test('formats compact Indonesian units cleanly', () {
      expect(CurrencyFormatter.formatCompact(500), 'Rp500');
      expect(CurrencyFormatter.formatCompact(250000), 'Rp250 rb');
      expect(CurrencyFormatter.formatCompact(1500000), 'Rp1,5 jt');
      expect(CurrencyFormatter.formatCompact(2000000000), 'Rp2 M');
    });
  });

  group('DateFormatter', () {
    test(
      'formats ISO dates, compact invoice date, timestamps, and greetings',
      () {
        final dt = DateTime(2026, 12, 21, 14, 5, 9);
        expect(DateFormatter.toIsoDate(dt), '2026-12-21');
        expect(DateFormatter.toCompactDate(dt), '20261221');
        expect(DateFormatter.toIsoTimestamp(dt), '2026-12-21T14:05:09');
        expect(DateFormatter.formatDate(dt), '21 Des 2026');
        expect(
          DateFormatter.formatDate(dt, fullMonth: true),
          '21 Desember 2026',
        );
        expect(DateFormatter.formatFullDayDate(dt), 'Senin, 21 Des 2026');
        expect(DateFormatter.formatShortDayMonth(dt), '21 Des');
        expect(DateFormatter.formatDateTime(dt), '21 Des 2026, 14:05');

        expect(DateFormatter.greetingForHour(7), 'Selamat Pagi');
        expect(DateFormatter.greetingForHour(12), 'Selamat Siang');
        expect(DateFormatter.greetingForHour(16), 'Selamat Sore');
        expect(DateFormatter.greetingForHour(21), 'Selamat Malam');
      },
    );
  });

  group('PasswordHasher', () {
    test('hashes with PBKDF2-HMAC-SHA256 salt and verifies accurately', () {
      final hash1 = PasswordHasher.hash('Rahasia@123', iterations: 1000);
      final hash2 = PasswordHasher.hash('Rahasia@123', iterations: 1000);

      expect(hash1, startsWith('pbkdf2_sha256\$1000\$'));
      expect(hash1, isNot(equals(hash2)));
      expect(hash1.contains('Rahasia@123'), isFalse);
      expect(PasswordHasher.verify('Rahasia@123', hash1), isTrue);
      expect(PasswordHasher.verify('Salah@123', hash1), isFalse);
      expect(PasswordHasher.verify('', hash1), isFalse);
      expect(PasswordHasher.verify('Rahasia@123', 'invalid_hash'), isFalse);

      final fixedSalt = Uint8List.fromList(List<int>.filled(16, 7));
      final detA = PasswordHasher.hash(
        'Test@1234',
        iterations: 1000,
        salt: fixedSalt,
      );
      final detB = PasswordHasher.hash(
        'Test@1234',
        iterations: 1000,
        salt: fixedSalt,
      );
      expect(detA, detB);
    });
  });

  group('BusinessValidators', () {
    test(
      'validates email, passwords, money, quantities, discounts, and methods',
      () {
        expect(BusinessValidators.validateEmail(''), isNotNull);
        expect(BusinessValidators.validateEmail('bukan-email'), isNotNull);
        expect(BusinessValidators.validateEmail('kasir@pos.test'), isNull);

        expect(BusinessValidators.validateLoginPassword(''), isNotNull);
        expect(BusinessValidators.validateLoginPassword('1234'), isNull);
        expect(BusinessValidators.validateNewPassword('1234567'), isNotNull);
        expect(BusinessValidators.validateNewPassword('12345678'), isNull);

        expect(
          () => BusinessValidators.requireNonNegativeMoney(-1, 'Diskon'),
          throwsA(isA<ValidationException>()),
        );
        expect(
          () => BusinessValidators.requirePositiveCashAmount(0),
          throwsA(isA<ValidationException>()),
        );
        expect(
          () => BusinessValidators.requirePositiveQuantity(0),
          throwsA(isA<ValidationException>()),
        );
        expect(
          () => BusinessValidators.requireDiscountWithinLimit(
            5001,
            5000,
            'Diskon',
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(
          () => BusinessValidators.requireValidPaymentMethod(
            AppConstants.paymentCredit,
            mobileUiOnly: true,
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(
          () => BusinessValidators.requireValidPaymentMethod(
            AppConstants.paymentCredit,
            mobileUiOnly: false,
          ),
          returnsNormally,
        );
      },
    );
  });
}
