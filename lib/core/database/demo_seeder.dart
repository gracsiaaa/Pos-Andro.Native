import 'dart:math';

import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/core/utils/password_hasher.dart';
import 'package:sqflite/sqflite.dart';

/// Offline demonstration account credentials used exclusively for seeding
/// hashed passwords and login screen quick-fill (`DEC-016`).
abstract final class DemoAccountSecrets {
  static const String ownerPassword = String.fromEnvironment(
    'DEMO_OWNER_SECRET',
    defaultValue: 'Owner@1234',
  );
  static const String adminPassword = String.fromEnvironment(
    'DEMO_ADMIN_SECRET',
    defaultValue: 'Admin@1234',
  );
  static const String cashierPassword = String.fromEnvironment(
    'DEMO_CASHIER_SECRET',
    defaultValue: 'Kasir@1234',
  );
}

/// Idempotent SQLite seeder producing realistic 30-day Indonesian retail POS data.
abstract final class DemoSeeder {
  static Future<void> seedIfEmpty(
    DatabaseExecutor txn, {
    DateTime? referenceNow,
  }) async {
    final roleRows = await txn.rawQuery('SELECT COUNT(*) AS cnt FROM roles');
    final roleCount = Sqflite.firstIntValue(roleRows) ?? 0;
    if (roleCount > 0) {
      return;
    }

    await _seedAll(txn, referenceNow: referenceNow);
  }

  static Future<void> resetAndSeed(
    DatabaseExecutor txn, {
    DateTime? referenceNow,
  }) async {
    // Reverse dependency order per DATABASE_SCHEMA.md Section 5.
    await txn.delete('cash_transactions');
    await txn.delete('transaction_details');
    await txn.delete('transactions');
    await txn.delete('stock_movements');
    await txn.delete('products');
    await txn.delete('suppliers');
    await txn.delete('categories');
    await txn.delete('users');
    await txn.delete('roles');

    await _seedAll(txn, referenceNow: referenceNow);
  }

  static Future<void> _seedAll(
    DatabaseExecutor txn, {
    DateTime? referenceNow,
  }) async {
    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final seedStart = today.subtract(const Duration(days: 31));
    final seedStartTs = DateFormatter.toIsoTimestamp(
      DateTime(seedStart.year, seedStart.month, seedStart.day, 8, 0),
    );

    // 1. Seed 3 fixed roles
    final ownerRoleId = await txn.insert('roles', {
      'name': AppConstants.roleOwner,
      'display_name': 'Owner / Manager',
      'created_at': seedStartTs,
      'updated_at': seedStartTs,
    });
    final adminRoleId = await txn.insert('roles', {
      'name': AppConstants.roleAdmin,
      'display_name': 'Administrator',
      'created_at': seedStartTs,
      'updated_at': seedStartTs,
    });
    final cashierRoleId = await txn.insert('roles', {
      'name': AppConstants.roleCashier,
      'display_name': 'Kasir',
      'created_at': seedStartTs,
      'updated_at': seedStartTs,
    });

    // 2. Seed 3 demo accounts with salted PBKDF2 hashes
    final ownerId = await txn.insert('users', {
      'role_id': ownerRoleId,
      'name': 'Budi Santoso',
      'email': AppConstants.demoOwnerEmail,
      'password_hash': PasswordHasher.hash(DemoAccountSecrets.ownerPassword),
      'is_active': 1,
      'created_at': seedStartTs,
      'updated_at': seedStartTs,
    });
    final adminId = await txn.insert('users', {
      'role_id': adminRoleId,
      'name': 'Rina Wijaya',
      'email': AppConstants.demoAdminEmail,
      'password_hash': PasswordHasher.hash(DemoAccountSecrets.adminPassword),
      'is_active': 1,
      'created_at': seedStartTs,
      'updated_at': seedStartTs,
    });
    final cashierId = await txn.insert('users', {
      'role_id': cashierRoleId,
      'name': 'Andi Pratama',
      'email': AppConstants.demoCashierEmail,
      'password_hash': PasswordHasher.hash(DemoAccountSecrets.cashierPassword),
      'is_active': 1,
      'created_at': seedStartTs,
      'updated_at': seedStartTs,
    });

    // 3. Seed 8 official categories
    final categoryIds = <int>[];
    for (final cat in _categories) {
      final id = await txn.insert('categories', {
        'name': cat.name,
        'slug': cat.slug,
        'description': cat.description,
        'created_at': seedStartTs,
        'updated_at': seedStartTs,
      });
      categoryIds.add(id);
    }

    // 4. Seed 5 suppliers
    final supplierIds = <int>[];
    for (final sup in _suppliers) {
      final id = await txn.insert('suppliers', {
        'name': sup.name,
        'phone': sup.phone,
        'email': sup.email,
        'address': sup.address,
        'contact_person': sup.contactPerson,
        'created_at': seedStartTs,
        'updated_at': seedStartTs,
      });
      supplierIds.add(id);
    }

    // 5. Plan 100 historical transactions across 30 days (daysAgo: 29..0)
    // Indices 0..3 -> target final stock = 0 (out of stock >= 3)
    // Indices 4..10 -> target final stock = 2..5 with min_stock = 10 (low stock >= 5)
    // Indices 11..49 -> target final stock = 24..60 (healthy stock; voided samples pick from here)
    final rng = Random(20260903);
    final plannedTransactions = <_PlannedTx>[];
    final netSoldByProduct = List<int>.filled(_products.length, 0);

    // Distribute 100 transactions: ~7 on today (dayOffset = 0), rest across 1..29 days ago
    final dayOffsets = <int>[
      for (var i = 0; i < 93; i++) 29 - (i * 29 ~/ 93),
      for (var i = 0; i < 7; i++) 0,
    ];

    final invoiceSeqPerDate = <String, int>{};

    for (var txIndex = 0; txIndex < 100; txIndex++) {
      final dayOffset = dayOffsets[txIndex];
      final txDateObj = today.subtract(Duration(days: dayOffset));
      final txDate = DateFormatter.toIsoDate(txDateObj);

      final hour = dayOffset == 0
          ? (8 + txIndex % 6).clamp(8, now.hour > 8 ? now.hour : 14)
          : 9 + rng.nextInt(11);
      final minute = rng.nextInt(60);
      final txTime = DateTime(
        txDateObj.year,
        txDateObj.month,
        txDateObj.day,
        hour,
        minute,
      );

      final seq = (invoiceSeqPerDate[txDate] ?? 0) + 1;
      invoiceSeqPerDate[txDate] = seq;
      final invoiceNumber =
          'INV-${DateFormatter.toCompactDate(txDateObj)}-${seq.toString().padLeft(4, '0')}';

      // Select 5 voided samples from healthy-product pool only (non-today for clarity, plus 1 recent)
      final isVoided =
          txIndex == 18 ||
          txIndex == 37 ||
          txIndex == 55 ||
          txIndex == 74 ||
          txIndex == 88;

      final paymentPool = <String>[
        AppConstants.paymentCash,
        AppConstants.paymentCash,
        AppConstants.paymentDebit,
        AppConstants.paymentQris,
      ];
      final paymentMethod = paymentPool[txIndex % paymentPool.length];
      final txUserId = switch (txIndex % 5) {
        0 => adminId,
        4 => ownerId,
        _ => cashierId,
      };

      final itemCount = isVoided ? 2 : 1 + (txIndex % 3);
      final selectedIndices = <int>{};
      while (selectedIndices.length < itemCount) {
        final candidate = isVoided
            ? 11 + rng.nextInt(_products.length - 11)
            : rng.nextInt(_products.length);
        selectedIndices.add(candidate);
      }

      final items = <_PlannedTxItem>[];
      for (final prodIdx in selectedIndices) {
        final qty = isVoided ? 1 : 1 + rng.nextInt(3);
        items.add(_PlannedTxItem(productIndex: prodIdx, quantity: qty));
        if (!isVoided) {
          netSoldByProduct[prodIdx] += qty;
        }
      }

      plannedTransactions.add(
        _PlannedTx(
          userId: txUserId,
          invoiceNumber: invoiceNumber,
          date: txDate,
          timestamp: DateFormatter.toIsoTimestamp(txTime),
          paymentMethod: paymentMethod,
          isVoided: isVoided,
          items: items,
        ),
      );
    }

    // 6. Seed 50 products with initial stock calibrated from netSoldByProduct
    final productIds = <int>[];
    final currentStock = List<int>.filled(_products.length, 0);

    for (var i = 0; i < _products.length; i++) {
      final spec = _products[i];
      final sold = netSoldByProduct[i];
      final int initialStock;
      final int minStock;

      if (i < 4) {
        // Ensure out-of-stock (final stock == 0)
        initialStock = sold > 0 ? sold : 5;
        minStock = 8;
      } else if (i < 11) {
        // Ensure positive low-stock (1 <= final stock <= min_stock)
        minStock = 10;
        initialStock = sold + 2 + (i % 4);
      } else {
        minStock = 8 + (i % 5);
        initialStock = sold + 25 + (i % 35);
      }

      currentStock[i] = initialStock;

      final prodId = await txn.insert('products', {
        'category_id': categoryIds[spec.categoryIndex],
        'supplier_id': supplierIds[spec.supplierIndex],
        'sku': spec.sku,
        'barcode': spec.barcode,
        'name': spec.name,
        'description': spec.description,
        'purchase_price': spec.purchasePrice,
        'selling_price': spec.sellingPrice,
        'stock': initialStock,
        'min_stock': minStock,
        'is_active': 1,
        'created_at': seedStartTs,
        'updated_at': seedStartTs,
      });
      productIds.add(prodId);

      await txn.insert('stock_movements', {
        'product_id': prodId,
        'user_id': adminId,
        'type': AppConstants.stockIn,
        'quantity': initialStock,
        'stock_before': 0,
        'stock_after': initialStock,
        'reference_type': 'initial_stock',
        'reference_id': prodId,
        'note': 'Stok awal demo produk',
        'created_at': seedStartTs,
        'updated_at': seedStartTs,
      });
    }

    // 7. Replay 100 historical transactions chronologically
    for (final tx in plannedTransactions) {
      var subtotal = 0;
      for (final item in tx.items) {
        final spec = _products[item.productIndex];
        subtotal += spec.sellingPrice * item.quantity;
      }

      final total = subtotal;
      final paidAmount = tx.paymentMethod == AppConstants.paymentCash
          ? _roundUpCashPayment(total)
          : total;
      final changeAmount = paidAmount - total;

      final txId = await txn.insert('transactions', {
        'user_id': tx.userId,
        'invoice_number': tx.invoiceNumber,
        'checkout_key': null,
        'date': tx.date,
        'subtotal': subtotal,
        'discount': 0,
        'tax': 0,
        'total': total,
        'paid_amount': paidAmount,
        'change_amount': changeAmount,
        'payment_method': tx.paymentMethod,
        'status': AppConstants.statusCompleted,
        'note': tx.isVoided ? 'Sampel transaksi void historis' : null,
        'created_at': tx.timestamp,
        'updated_at': tx.timestamp,
      });

      for (final item in tx.items) {
        final spec = _products[item.productIndex];
        final prodId = productIds[item.productIndex];
        final itemSubtotal = spec.sellingPrice * item.quantity;

        await txn.insert('transaction_details', {
          'transaction_id': txId,
          'product_id': prodId,
          'product_name': spec.name,
          'quantity': item.quantity,
          'unit_price': spec.sellingPrice,
          'purchase_price': spec.purchasePrice,
          'discount': 0,
          'subtotal': itemSubtotal,
          'created_at': tx.timestamp,
          'updated_at': tx.timestamp,
        });

        final before = currentStock[item.productIndex];
        final after = before - item.quantity;
        currentStock[item.productIndex] = after;

        await txn.update(
          'products',
          {'stock': after, 'updated_at': tx.timestamp},
          where: 'id = ?',
          whereArgs: [prodId],
        );

        await txn.insert('stock_movements', {
          'product_id': prodId,
          'user_id': tx.userId,
          'type': AppConstants.stockOut,
          'quantity': item.quantity,
          'stock_before': before,
          'stock_after': after,
          'reference_type': 'transaction',
          'reference_id': txId,
          'note': 'Penjualan ${tx.invoiceNumber}',
          'created_at': tx.timestamp,
          'updated_at': tx.timestamp,
        });
      }

      if (tx.paymentMethod == AppConstants.paymentCash) {
        await txn.insert('cash_transactions', {
          'user_id': tx.userId,
          'type': AppConstants.cashIn,
          'amount': total,
          'description': 'Penjualan Tunai ${tx.invoiceNumber}',
          'reference_type': 'sale',
          'reference_id': txId,
          'date': tx.date,
          'created_at': tx.timestamp,
          'updated_at': tx.timestamp,
        });
      }

      if (tx.isVoided) {
        await txn.update(
          'transactions',
          {'status': AppConstants.statusVoided, 'updated_at': tx.timestamp},
          where: 'id = ?',
          whereArgs: [txId],
        );

        for (final item in tx.items) {
          final prodId = productIds[item.productIndex];
          final before = currentStock[item.productIndex];
          final after = before + item.quantity;
          currentStock[item.productIndex] = after;

          await txn.update(
            'products',
            {'stock': after, 'updated_at': tx.timestamp},
            where: 'id = ?',
            whereArgs: [prodId],
          );

          await txn.insert('stock_movements', {
            'product_id': prodId,
            'user_id': adminId,
            'type': AppConstants.stockReturn,
            'quantity': item.quantity,
            'stock_before': before,
            'stock_after': after,
            'reference_type': 'void_transaction',
            'reference_id': txId,
            'note': 'Retur void ${tx.invoiceNumber}',
            'created_at': tx.timestamp,
            'updated_at': tx.timestamp,
          });
        }

        if (tx.paymentMethod == AppConstants.paymentCash) {
          await txn.insert('cash_transactions', {
            'user_id': adminId,
            'type': AppConstants.cashOut,
            'amount': total,
            'description': 'Pembatalan Penjualan Tunai ${tx.invoiceNumber}',
            'reference_type': 'void_sale',
            'reference_id': txId,
            'date': tx.date,
            'created_at': tx.timestamp,
            'updated_at': tx.timestamp,
          });
        }
      }
    }

    // Ensure any product index 0..3 that wasn't sold yet reaches stock == 0 cleanly
    // by inserting a small completed sale today if needed? No, 100 tx * ~2 items = ~200 lines across 50 products,
    // and let's force items 0..3 to be picked in today's/recent tx if netSold == 0,
    // OR if any product 0..3 happened to have 0 sales, adjust initial stock was 5; let's verify:
    for (var i = 0; i < 4; i++) {
      if (currentStock[i] > 0) {
        final prodId = productIds[i];
        final qty = currentStock[i];
        final spec = _products[i];
        final yesterday = DateFormatter.toIsoDate(
          today.subtract(const Duration(days: 1)),
        );
        final ts = DateFormatter.toIsoTimestamp(
          today.subtract(const Duration(days: 1, hours: 10)),
        );
        final seq = (invoiceSeqPerDate[yesterday] ?? 0) + 1;
        invoiceSeqPerDate[yesterday] = seq;
        final inv =
            'INV-${DateFormatter.toCompactDate(today.subtract(const Duration(days: 1)))}-${seq.toString().padLeft(4, '0')}';

        // Adjust stock cleanly via adjustment movement so transaction count stays 100
        currentStock[i] = 0;
        await txn.update(
          'products',
          {'stock': 0, 'updated_at': ts},
          where: 'id = ?',
          whereArgs: [prodId],
        );
        await txn.insert('stock_movements', {
          'product_id': prodId,
          'user_id': adminId,
          'type': AppConstants.stockAdjustment,
          'quantity': qty,
          'stock_before': qty,
          'stock_after': 0,
          'reference_type': 'manual_adjustment',
          'reference_id': prodId,
          'note': 'Penyesuaian stok habis (${spec.name} / $inv)',
          'created_at': ts,
          'updated_at': ts,
        });
      }
    }

    // Add 2 manual cash entries (modal awal kasir hari ini & pengeluaran operasional)
    final todayDate = DateFormatter.toIsoDate(today);
    final todayMorningTs = DateFormatter.toIsoTimestamp(
      DateTime(today.year, today.month, today.day, 8, 5),
    );
    await txn.insert('cash_transactions', {
      'user_id': adminId,
      'type': AppConstants.cashIn,
      'amount': 250000,
      'description': 'Modal awal laci kasir',
      'reference_type': 'manual_entry',
      'reference_id': null,
      'date': todayDate,
      'created_at': todayMorningTs,
      'updated_at': todayMorningTs,
    });
    await txn.insert('cash_transactions', {
      'user_id': adminId,
      'type': AppConstants.cashOut,
      'amount': 35000,
      'description': 'Beli kantong plastik & kertas struk',
      'reference_type': 'manual_entry',
      'reference_id': null,
      'date': todayDate,
      'created_at': todayMorningTs,
      'updated_at': todayMorningTs,
    });
  }

  static int _roundUpCashPayment(int total) {
    if (total % 50000 == 0) return total;
    if (total <= 10000) return 10000;
    if (total <= 20000) return 20000;
    if (total <= 50000) return 50000;
    return ((total + 9999) ~/ 10000) * 10000;
  }
}

class _CategorySeed {
  const _CategorySeed(this.name, this.slug, this.description);
  final String name;
  final String slug;
  final String description;
}

class _SupplierSeed {
  const _SupplierSeed({
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    required this.contactPerson,
  });

  final String name;
  final String phone;
  final String email;
  final String address;
  final String contactPerson;
}

class _ProductSeed {
  const _ProductSeed({
    required this.categoryIndex,
    required this.supplierIndex,
    required this.sku,
    required this.barcode,
    required this.name,
    required this.description,
    required this.purchasePrice,
    required this.sellingPrice,
  });

  final int categoryIndex;
  final int supplierIndex;
  final String sku;
  final String barcode;
  final String name;
  final String description;
  final int purchasePrice;
  final int sellingPrice;
}

class _PlannedTx {
  const _PlannedTx({
    required this.userId,
    required this.invoiceNumber,
    required this.date,
    required this.timestamp,
    required this.paymentMethod,
    required this.isVoided,
    required this.items,
  });

  final int userId;
  final String invoiceNumber;
  final String date;
  final String timestamp;
  final String paymentMethod;
  final bool isVoided;
  final List<_PlannedTxItem> items;
}

class _PlannedTxItem {
  const _PlannedTxItem({required this.productIndex, required this.quantity});
  final int productIndex;
  final int quantity;
}

const List<_CategorySeed> _categories = <_CategorySeed>[
  _CategorySeed(
    'Makanan Ringan',
    'makanan-ringan',
    'Camilan, keripik, biskuit',
  ),
  _CategorySeed('Minuman', 'minuman', 'Air mineral, teh, kopi, jus kemasan'),
  _CategorySeed(
    'Makanan Instan',
    'makanan-instan',
    'Mi instan dan makanan siap seduh',
  ),
  _CategorySeed('Sembako', 'sembako', 'Beras, minyak goreng, gula, tepung'),
  _CategorySeed('Produk Susu', 'produk-susu', 'Susu UHT, kental manis, yogurt'),
  _CategorySeed(
    'Perawatan Tubuh',
    'perawatan-tubuh',
    'Sabun, sampo, pasta gigi',
  ),
  _CategorySeed(
    'Kebutuhan Rumah Tangga',
    'kebutuhan-rumah-tangga',
    'Deterjen, tisu, pewangi',
  ),
  _CategorySeed(
    'Alat Tulis',
    'alat-tulis',
    'Buku tulis, pulpen, perlengkapan sekolah',
  ),
];

const List<_SupplierSeed> _suppliers = <_SupplierSeed>[
  _SupplierSeed(
    name: 'PT Sumber Makmur Nusantara',
    phone: '021-5550101',
    email: 'order@sumbermakmur.id',
    address: 'Jl. Industri Raya No. 12, Jakarta Barat',
    contactPerson: 'Hendra Kusuma',
  ),
  _SupplierSeed(
    name: 'CV Segar Jaya Distribusi',
    phone: '021-5550202',
    email: 'distribusi@segarjaya.id',
    address: 'Jl. Gatot Subroto Kav. 45, Tangerang',
    contactPerson: 'Siti Aminah',
  ),
  _SupplierSeed(
    name: 'PT Pangan Sejahtera Abadi',
    phone: '022-4200303',
    email: 'sales@pangansejahtera.id',
    address: 'Jl. Soekarno Hatta No. 88, Bandung',
    contactPerson: 'Bagus Prakoso',
  ),
  _SupplierSeed(
    name: 'UD Bersih Prima Mandiri',
    phone: '031-7310404',
    email: 'cs@bersihprima.id',
    address: 'Jl. Rungkut Industri III No. 19, Surabaya',
    contactPerson: 'Dewi Lestari',
  ),
  _SupplierSeed(
    name: 'CV Pena Karya Sentosa',
    phone: '024-8410505',
    email: 'halo@penakarya.id',
    address: 'Jl. Pemuda No. 54, Semarang',
    contactPerson: 'Agus Salim',
  ),
];

const List<_ProductSeed> _products = <_ProductSeed>[
  // 0..3: Out-of-stock target products
  _ProductSeed(
    categoryIndex: 0,
    supplierIndex: 0,
    sku: 'SNK-001',
    barcode: '8991001000011',
    name: 'Chitato Rasa Sapi Panggang 68g',
    description: 'Keripik kentang renyah rasa sapi panggang',
    purchasePrice: 8200,
    sellingPrice: 11000,
  ),
  _ProductSeed(
    categoryIndex: 1,
    supplierIndex: 1,
    sku: 'MIN-001',
    barcode: '8991001000028',
    name: 'Aqua Air Mineral 600ml',
    description: 'Air minum mineral kemasan botol 600ml',
    purchasePrice: 2400,
    sellingPrice: 4000,
  ),
  _ProductSeed(
    categoryIndex: 2,
    supplierIndex: 2,
    sku: 'INS-001',
    barcode: '8991001000035',
    name: 'Indomie Goreng Original 85g',
    description: 'Mi instan goreng favorit keluarga',
    purchasePrice: 2600,
    sellingPrice: 3500,
  ),
  _ProductSeed(
    categoryIndex: 3,
    supplierIndex: 2,
    sku: 'SMB-001',
    barcode: '8991001000042',
    name: 'Minyak Goreng Bimoli 1 Liter',
    description: 'Minyak goreng kelapa sawit kemasan pouch 1L',
    purchasePrice: 16500,
    sellingPrice: 19500,
  ),
  // 4..10: Low-stock target products
  _ProductSeed(
    categoryIndex: 4,
    supplierIndex: 1,
    sku: 'SUS-001',
    barcode: '8991001000059',
    name: 'Ultra Milk Full Cream 250ml',
    description: 'Susu UHT rasa full cream 250ml',
    purchasePrice: 5400,
    sellingPrice: 7000,
  ),
  _ProductSeed(
    categoryIndex: 5,
    supplierIndex: 3,
    sku: 'PRW-001',
    barcode: '8991001000066',
    name: 'Lifebuoy Sabun Batang Total 10',
    description: 'Sabun mandi batang antibakteri 70g',
    purchasePrice: 3200,
    sellingPrice: 4500,
  ),
  _ProductSeed(
    categoryIndex: 6,
    supplierIndex: 3,
    sku: 'RTG-001',
    barcode: '8991001000073',
    name: 'Rinso Anti Noda Molto 770g',
    description: 'Deterjen bubuk dengan pewangi Molto',
    purchasePrice: 19500,
    sellingPrice: 24000,
  ),
  _ProductSeed(
    categoryIndex: 7,
    supplierIndex: 4,
    sku: 'ATK-001',
    barcode: '8991001000080',
    name: 'Buku Tulis Sinar Dunia 38 Lembar',
    description: 'Buku tulis bergaris isi 38 lembar',
    purchasePrice: 3000,
    sellingPrice: 4500,
  ),
  _ProductSeed(
    categoryIndex: 0,
    supplierIndex: 0,
    sku: 'SNK-002',
    barcode: '8991001000097',
    name: 'Oreo Sandwich Cokelat 119g',
    description: 'Biskuit cokelat dengan krim vanila',
    purchasePrice: 7500,
    sellingPrice: 10000,
  ),
  _ProductSeed(
    categoryIndex: 1,
    supplierIndex: 1,
    sku: 'MIN-002',
    barcode: '8991001000103',
    name: 'Teh Pucuk Harum 350ml',
    description: 'Minuman teh melati kemasan botol 350ml',
    purchasePrice: 2700,
    sellingPrice: 4000,
  ),
  _ProductSeed(
    categoryIndex: 2,
    supplierIndex: 2,
    sku: 'INS-002',
    barcode: '8991001000110',
    name: 'Pop Mie Rasa Ayam Bawang 75g',
    description: 'Mi instan cup rasa ayam bawang',
    purchasePrice: 4200,
    sellingPrice: 6000,
  ),
  // 11..49: Healthy stock products
  _ProductSeed(
    categoryIndex: 0,
    supplierIndex: 0,
    sku: 'SNK-003',
    barcode: '8991001000127',
    name: 'Beng-Beng Wafer Cokelat 25g',
    description: 'Wafer karamel berlapis cokelat renyah',
    purchasePrice: 1800,
    sellingPrice: 2500,
  ),
  _ProductSeed(
    categoryIndex: 0,
    supplierIndex: 0,
    sku: 'SNK-004',
    barcode: '8991001000134',
    name: 'SilverQueen Cashew 58g',
    description: 'Cokelat susu dengan kacang mete',
    purchasePrice: 11500,
    sellingPrice: 15000,
  ),
  _ProductSeed(
    categoryIndex: 0,
    supplierIndex: 0,
    sku: 'SNK-005',
    barcode: '8991001000141',
    name: 'Kusuka Keripik Singkong Balado 60g',
    description: 'Keripik singkong rasa balado pedas manis',
    purchasePrice: 4800,
    sellingPrice: 6500,
  ),
  _ProductSeed(
    categoryIndex: 0,
    supplierIndex: 0,
    sku: 'SNK-006',
    barcode: '8991001000158',
    name: 'Roma Biskuit Kelapa 300g',
    description: 'Biskuit rasa kelapa panggang',
    purchasePrice: 9200,
    sellingPrice: 12000,
  ),
  _ProductSeed(
    categoryIndex: 0,
    supplierIndex: 0,
    sku: 'SNK-007',
    barcode: '8991001000165',
    name: 'Tango Wafer Cokelat 110g',
    description: 'Wafer renyah berlapis krim cokelat',
    purchasePrice: 6200,
    sellingPrice: 8500,
  ),
  _ProductSeed(
    categoryIndex: 1,
    supplierIndex: 1,
    sku: 'MIN-003',
    barcode: '8991001000172',
    name: 'Le Minerale 600ml',
    description: 'Air mineral dengan proteksi tutup ganda',
    purchasePrice: 2300,
    sellingPrice: 3500,
  ),
  _ProductSeed(
    categoryIndex: 1,
    supplierIndex: 1,
    sku: 'MIN-004',
    barcode: '8991001000189',
    name: 'Good Day Cappuccino 250ml',
    description: 'Kopi siap minum rasa cappuccino',
    purchasePrice: 5200,
    sellingPrice: 7000,
  ),
  _ProductSeed(
    categoryIndex: 1,
    supplierIndex: 1,
    sku: 'MIN-005',
    barcode: '8991001000196',
    name: 'Pocari Sweat 500ml',
    description: 'Minuman isotonik pengganti ion tubuh',
    purchasePrice: 6200,
    sellingPrice: 8500,
  ),
  _ProductSeed(
    categoryIndex: 1,
    supplierIndex: 1,
    sku: 'MIN-006',
    barcode: '8991001000202',
    name: 'Floridina Orange 350ml',
    description: 'Minuman jus jeruk dengan bulir asli',
    purchasePrice: 2600,
    sellingPrice: 4000,
  ),
  _ProductSeed(
    categoryIndex: 1,
    supplierIndex: 1,
    sku: 'MIN-007',
    barcode: '8991001000219',
    name: 'Kopiko Lucky Day 180ml',
    description: 'Kopi susu dingin siap minum',
    purchasePrice: 4800,
    sellingPrice: 6500,
  ),
  _ProductSeed(
    categoryIndex: 2,
    supplierIndex: 2,
    sku: 'INS-003',
    barcode: '8991001000226',
    name: 'Indomie Soto Mie 70g',
    description: 'Mi instan kuah rasa soto spesial',
    purchasePrice: 2500,
    sellingPrice: 3500,
  ),
  _ProductSeed(
    categoryIndex: 2,
    supplierIndex: 2,
    sku: 'INS-004',
    barcode: '8991001000233',
    name: 'Mie Sedaap Goreng 90g',
    description: 'Mi goreng dengan bawang goreng kriuk',
    purchasePrice: 2500,
    sellingPrice: 3500,
  ),
  _ProductSeed(
    categoryIndex: 2,
    supplierIndex: 2,
    sku: 'INS-005',
    barcode: '8991001000240',
    name: 'Energen Cokelat 1 Renceng (10x30g)',
    description: 'Minuman sereal bergizi rasa cokelat',
    purchasePrice: 17500,
    sellingPrice: 22000,
  ),
  _ProductSeed(
    categoryIndex: 2,
    supplierIndex: 2,
    sku: 'INS-006',
    barcode: '8991001000257',
    name: 'Quaker Oats Instan 200g',
    description: 'Oatmeal instan siap seduh air panas',
    purchasePrice: 11800,
    sellingPrice: 15000,
  ),
  _ProductSeed(
    categoryIndex: 3,
    supplierIndex: 2,
    sku: 'SMB-002',
    barcode: '8991001000264',
    name: 'Beras Ramos Setra 5 Kg',
    description: 'Beras putih pulen kemasan 5 kilogram',
    purchasePrice: 67000,
    sellingPrice: 74500,
  ),
  _ProductSeed(
    categoryIndex: 3,
    supplierIndex: 2,
    sku: 'SMB-003',
    barcode: '8991001000271',
    name: 'Gula Pasir Gulaku 1 Kg',
    description: 'Gula tebu murni kemasan 1 kilogram',
    purchasePrice: 15200,
    sellingPrice: 18000,
  ),
  _ProductSeed(
    categoryIndex: 3,
    supplierIndex: 2,
    sku: 'SMB-004',
    barcode: '8991001000288',
    name: 'Tepung Terigu Segitiga Biru 1 Kg',
    description: 'Tepung terigu serbaguna protein sedang',
    purchasePrice: 11200,
    sellingPrice: 14000,
  ),
  _ProductSeed(
    categoryIndex: 3,
    supplierIndex: 2,
    sku: 'SMB-005',
    barcode: '8991001000295',
    name: 'Kecap Manis Bango 520ml',
    description: 'Kecap manis kedelai hitam kemasan pouch',
    purchasePrice: 19500,
    sellingPrice: 23500,
  ),
  _ProductSeed(
    categoryIndex: 3,
    supplierIndex: 2,
    sku: 'SMB-006',
    barcode: '8991001000301',
    name: 'Garam Dapur Refina 500g',
    description: 'Garam beryodium halus kemasan 500g',
    purchasePrice: 3800,
    sellingPrice: 5500,
  ),
  _ProductSeed(
    categoryIndex: 4,
    supplierIndex: 1,
    sku: 'SUS-002',
    barcode: '8991001000318',
    name: 'Bear Brand Susu Steril 189ml',
    description: 'Susu sapi murni steril siap minum',
    purchasePrice: 9200,
    sellingPrice: 11500,
  ),
  _ProductSeed(
    categoryIndex: 4,
    supplierIndex: 1,
    sku: 'SUS-003',
    barcode: '8991001000325',
    name: 'Frisian Flag Kental Manis Putih 545g',
    description: 'Krimer kental manis kemasan pouch',
    purchasePrice: 13800,
    sellingPrice: 17000,
  ),
  _ProductSeed(
    categoryIndex: 4,
    supplierIndex: 1,
    sku: 'SUS-004',
    barcode: '8991001000332',
    name: 'Cimory Yogurt Drink Blueberry 240ml',
    description: 'Minuman yogurt segar rasa blueberry',
    purchasePrice: 7800,
    sellingPrice: 10000,
  ),
  _ProductSeed(
    categoryIndex: 4,
    supplierIndex: 1,
    sku: 'SUS-005',
    barcode: '8991001000349',
    name: 'Milo UHT Active-Go 180ml',
    description: 'Minuman susu cokelat malt UHT',
    purchasePrice: 4800,
    sellingPrice: 6500,
  ),
  _ProductSeed(
    categoryIndex: 4,
    supplierIndex: 1,
    sku: 'SUS-006',
    barcode: '8991001000356',
    name: 'Dancow Fortigro Full Cream 400g',
    description: 'Susu bubuk pertumbuhan keluarga',
    purchasePrice: 38500,
    sellingPrice: 45000,
  ),
  _ProductSeed(
    categoryIndex: 5,
    supplierIndex: 3,
    sku: 'PRW-002',
    barcode: '8991001000363',
    name: 'Pepsodent Pasta Gigi Pencegah Gigi Berlubang 190g',
    description: 'Pasta gigi perlindungan keluarga 190g',
    purchasePrice: 10500,
    sellingPrice: 13500,
  ),
  _ProductSeed(
    categoryIndex: 5,
    supplierIndex: 3,
    sku: 'PRW-003',
    barcode: '8991001000370',
    name: 'Clear Sampo Anti Ketombe 160ml',
    description: 'Sampo menthol segar anti ketombe',
    purchasePrice: 18500,
    sellingPrice: 23000,
  ),
  _ProductSeed(
    categoryIndex: 5,
    supplierIndex: 3,
    sku: 'PRW-004',
    barcode: '8991001000387',
    name: 'Rexona Roll On Men Ice Cool 45ml',
    description: 'Deodoran anti perspirant pria',
    purchasePrice: 14500,
    sellingPrice: 18500,
  ),
  _ProductSeed(
    categoryIndex: 5,
    supplierIndex: 3,
    sku: 'PRW-005',
    barcode: '8991001000394',
    name: 'Biore Body Foam Guard 400ml',
    description: 'Sabun cair antibakteri kemasan isi ulang',
    purchasePrice: 20500,
    sellingPrice: 25500,
  ),
  _ProductSeed(
    categoryIndex: 5,
    supplierIndex: 3,
    sku: 'PRW-006',
    barcode: '8991001000400',
    name: 'Garnier Micellar Water Pink 125ml',
    description: 'Pembersih wajah lembut untuk kulit sensitif',
    purchasePrice: 26500,
    sellingPrice: 33000,
  ),
  _ProductSeed(
    categoryIndex: 6,
    supplierIndex: 3,
    sku: 'RTG-002',
    barcode: '8991001000417',
    name: 'Sunlight Pencuci Piring Jeruk Nipis 650ml',
    description: 'Sabun cuci piring ekstrak jeruk nipis',
    purchasePrice: 11200,
    sellingPrice: 14500,
  ),
  _ProductSeed(
    categoryIndex: 6,
    supplierIndex: 3,
    sku: 'RTG-003',
    barcode: '8991001000424',
    name: 'Paseo Facial Tissue Soft Pack 250 Sheets',
    description: 'Tisu wajah lembut 2 ply isi 250 lembar',
    purchasePrice: 10800,
    sellingPrice: 14000,
  ),
  _ProductSeed(
    categoryIndex: 6,
    supplierIndex: 3,
    sku: 'RTG-004',
    barcode: '8991001000431',
    name: 'Molto Pelembut Pakaian Eau de Parfum 680ml',
    description: 'Pelembut dan pewangi pakaian konsentrat',
    purchasePrice: 17500,
    sellingPrice: 22000,
  ),
  _ProductSeed(
    categoryIndex: 6,
    supplierIndex: 3,
    sku: 'RTG-005',
    barcode: '8991001000448',
    name: 'Baygon Aerosol Lavender 600ml',
    description: 'Pembasmi serangga aroma lavender',
    purchasePrice: 31000,
    sellingPrice: 38000,
  ),
  _ProductSeed(
    categoryIndex: 6,
    supplierIndex: 3,
    sku: 'RTG-006',
    barcode: '8991001000455',
    name: 'Vixal Pembersih Kamar Mandi Biru 750ml',
    description: 'Cairan pembersih keramik porselen',
    purchasePrice: 14200,
    sellingPrice: 18000,
  ),
  _ProductSeed(
    categoryIndex: 7,
    supplierIndex: 4,
    sku: 'ATK-002',
    barcode: '8991001000462',
    name: 'Pulpen Standard AE7 Hitam',
    description: 'Pulpen tinta hitam mata pena 0.5mm',
    purchasePrice: 1900,
    sellingPrice: 3000,
  ),
  _ProductSeed(
    categoryIndex: 7,
    supplierIndex: 4,
    sku: 'ATK-003',
    barcode: '8991001000479',
    name: 'Pensil Faber-Castell 2B',
    description: 'Pensil ujian standar komputer 2B',
    purchasePrice: 3400,
    sellingPrice: 5000,
  ),
  _ProductSeed(
    categoryIndex: 7,
    supplierIndex: 4,
    sku: 'ATK-004',
    barcode: '8991001000486',
    name: 'Penghapus Steadler Rasoplast Putih',
    description: 'Penghapus pensil bersih tanpa serbuk berlebih',
    purchasePrice: 2800,
    sellingPrice: 4500,
  ),
  _ProductSeed(
    categoryIndex: 7,
    supplierIndex: 4,
    sku: 'ATK-005',
    barcode: '8991001000493',
    name: 'Spidol Snowman Permanent Hitam',
    description: 'Spidol permanen serbaguna tahan air',
    purchasePrice: 6500,
    sellingPrice: 9000,
  ),
  _ProductSeed(
    categoryIndex: 7,
    supplierIndex: 4,
    sku: 'ATK-006',
    barcode: '8991001000509',
    name: 'Lem Kertas Kenko Stick 15g',
    description: 'Lem stik praktis untuk kertas dan kerajinan',
    purchasePrice: 4200,
    sellingPrice: 6500,
  ),
];
