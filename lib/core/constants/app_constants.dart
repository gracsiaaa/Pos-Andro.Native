/// Stable application constants matching docs/DATABASE_SCHEMA.md and DECISIONS.md.
abstract final class AppConstants {
  static const String appName = 'POS';
  static const String databaseName = 'pos_andro.db';
  static const int databaseVersion = 1;

  // Fixed role keys (roles.name)
  static const String roleOwner = 'owner';
  static const String roleAdmin = 'admin';
  static const String roleCashier = 'cashier';

  // Payment methods (DEC-014, DEC-017)
  static const String paymentCash = 'cash';
  static const String paymentDebit = 'debit';
  static const String paymentQris = 'qris';
  static const String paymentCredit = 'credit';

  static const List<String> allPaymentMethods = <String>[
    paymentCash,
    paymentDebit,
    paymentCredit,
    paymentQris,
  ];

  static const List<String> mobileUiPaymentMethods = <String>[
    paymentCash,
    paymentDebit,
    paymentQris,
  ];

  // Transaction statuses
  static const String statusCompleted = 'completed';
  static const String statusVoided = 'voided';
  static const String statusPending = 'pending';

  // Stock movement types
  static const String stockIn = 'in';
  static const String stockOut = 'out';
  static const String stockAdjustment = 'adjustment';
  static const String stockReturn = 'return';

  // Cash transaction types
  static const String cashIn = 'in';
  static const String cashOut = 'out';

  // Demo account emails (DEC-016)
  static const String demoOwnerEmail = 'owner@pos.test';
  static const String demoAdminEmail = 'admin@pos.test';
  static const String demoCashierEmail = 'cashier@pos.test';
}
