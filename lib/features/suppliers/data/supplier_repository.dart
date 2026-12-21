import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/suppliers/data/supplier_model.dart';
import 'package:sqflite/sqflite.dart';

class SupplierRepository {
  Future<List<SupplierModel>> getAll(DatabaseExecutor db) async {
    final rows = await db.rawQuery('''
SELECT s.*, COUNT(p.id) AS product_count
FROM suppliers s
LEFT JOIN products p ON p.supplier_id = s.id
GROUP BY s.id
ORDER BY s.name ASC
''');
    return rows.map(SupplierModel.fromMap).toList();
  }

  Future<SupplierModel?> findById(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery(
      '''
SELECT s.*, COUNT(p.id) AS product_count
FROM suppliers s
LEFT JOIN products p ON p.supplier_id = s.id
WHERE s.id = ?
GROUP BY s.id
LIMIT 1
''',
      [id],
    );
    if (rows.isEmpty) return null;
    return SupplierModel.fromMap(rows.first);
  }

  Future<int> create(
    DatabaseExecutor db, {
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    return db.insert('suppliers', {
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'contact_person': contactPerson,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<void> update(
    DatabaseExecutor db, {
    required int id,
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    await db.update(
      'suppliers',
      {
        'name': name,
        'phone': phone,
        'email': email,
        'address': address,
        'contact_person': contactPerson,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(DatabaseExecutor db, int id) async {
    await db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }
}
