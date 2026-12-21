import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/demo_seeder.dart';
import 'package:pos_andro/core/utils/password_hasher.dart';
import 'package:sqflite/sqflite.dart';

import '../../helpers/test_db_helper.dart';

void main() {
  test('SQLite schema enforces PRAGMA foreign_keys, 9 tables, and checkout_key uniqueness (DEC-020)', () async {
    final ctx = await createTestDatabaseContext();
    addTearDown(ctx.dispose);

    final db = await ctx.database.database;

    final fkRows = await db.rawQuery('PRAGMA foreign_keys;');
    expect(fkRows.first.values.first, 1);

    final tableRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name ASC",
    );
    final tableNames = tableRows.map((r) => r['name']! as String).toSet();
    expect(
      tableNames,
      containsAll(<String>{
        'roles',
        'users',
        'categories',
        'suppliers',
        'products',
        'stock_movements',
        'transactions',
        'transaction_details',
        'cash_transactions',
      }),
    );

    // Foreign key rejection check
    expect(
      () => db.insert('users', {
        'role_id': 9999,
        'name': 'Invalid Role User',
        'email': 'invalid_role@pos.test',
        'password_hash': 'pbkdf2_sha256\$1000\$00\$00',
        'is_active': 1,
        'created_at': '2026-12-21T08:00:00',
        'updated_at': '2026-12-21T08:00:00',
      }),
      throwsA(isA<DatabaseException>()),
    );

    // Unique checkout_key enforcement (`DEC-020`)
    final userRow = (await db.query('users', limit: 1)).first;
    final userId = userRow['id']! as int;
    await db.insert('transactions', {
      'user_id': userId,
      'invoice_number': 'INV-20261221-9001',
      'checkout_key': 'chk-unique-001',
      'date': '2026-12-21',
      'subtotal': 10000,
      'discount': 0,
      'tax': 0,
      'total': 10000,
      'paid_amount': 10000,
      'change_amount': 0,
      'payment_method': 'cash',
      'status': 'completed',
      'created_at': '2026-12-21T08:00:00',
      'updated_at': '2026-12-21T08:00:00',
    });
    expect(
      () => db.insert('transactions', {
        'user_id': userId,
        'invoice_number': 'INV-20261221-9002',
        'checkout_key': 'chk-unique-001',
        'date': '2026-12-21',
        'subtotal': 10000,
        'discount': 0,
        'tax': 0,
        'total': 10000,
        'paid_amount': 10000,
        'change_amount': 0,
        'payment_method': 'cash',
        'status': 'completed',
        'created_at': '2026-12-21T08:01:00',
        'updated_at': '2026-12-21T08:01:00',
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('DemoSeeder creates idempotent 30-day dataset with hashed credentials and exact counts', () async {
    final ctx = await createTestDatabaseContext();
    addTearDown(ctx.dispose);

    final db = await ctx.database.database;

    expect(
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM roles')),
      3,
    );
    expect(
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users')),
      3,
    );
    expect(
      Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM categories'),
      ),
      8,
    );
    expect(
      Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM suppliers'),
      ),
      5,
    );
    expect(
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM products')),
      50,
    );
    expect(
      Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM transactions'),
      ),
      100,
    );
    expect(
      Sqflite.firstIntValue(
        await db.rawQuery(
          "SELECT COUNT(*) FROM transactions WHERE status = 'voided'",
        ),
      ),
      5,
    );

    final outOfStock = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM products WHERE stock = 0'),
    )!;
    final lowStock = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM products WHERE stock > 0 AND stock <= min_stock',
      ),
    )!;
    expect(outOfStock, greaterThanOrEqualTo(3));
    expect(lowStock, greaterThanOrEqualTo(5));

    // Verify passwords are never plaintext in SQLite and verify correctly
    final userRows = await db.query('users');
    for (final row in userRows) {
      final hash = row['password_hash']! as String;
      final email = row['email']! as String;
      expect(hash, startsWith('pbkdf2_sha256\$'));
      expect(hash, isNot(contains(DemoAccountSecrets.ownerPassword)));
      expect(hash, isNot(contains(DemoAccountSecrets.adminPassword)));
      expect(hash, isNot(contains(DemoAccountSecrets.cashierPassword)));

      if (email == AppConstants.demoOwnerEmail) {
        expect(
          PasswordHasher.verify(DemoAccountSecrets.ownerPassword, hash),
          isTrue,
        );
      } else if (email == AppConstants.demoAdminEmail) {
        expect(
          PasswordHasher.verify(DemoAccountSecrets.adminPassword, hash),
          isTrue,
        );
      } else if (email == AppConstants.demoCashierEmail) {
        expect(
          PasswordHasher.verify(DemoAccountSecrets.cashierPassword, hash),
          isTrue,
        );
      }
    }

    // Calling seedIfEmpty again does not duplicate rows
    await db.transaction((txn) async {
      await DemoSeeder.seedIfEmpty(txn);
    });
    expect(
      Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM transactions'),
      ),
      100,
    );
    expect(
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM products')),
      50,
    );
  });

  test('AppDatabase.resetDemoData atomically restores exact baseline counts (MOB-BR-008)', () async {
    final ctx = await createTestDatabaseContext();
    addTearDown(ctx.dispose);

    final db = await ctx.database.database;
    await db.insert('categories', {
      'name': 'Kategori Sementara',
      'slug': 'kategori-sementara',
      'created_at': '2026-12-21T08:00:00',
      'updated_at': '2026-12-21T08:00:00',
    });
    expect(
      Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM categories'),
      ),
      9,
    );

    await ctx.database.resetDemoData();

    expect(
      Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM categories'),
      ),
      8,
    );
    expect(
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM products')),
      50,
    );
    expect(
      Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM transactions'),
      ),
      100,
    );
  });
}
