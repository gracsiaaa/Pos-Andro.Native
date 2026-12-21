import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/products/data/product_model.dart';
import 'package:sqflite/sqflite.dart';

class ProductRepository {
  Future<List<ProductModel>> getAll(
    DatabaseExecutor db, {
    String? search,
    int? categoryId,
    int? supplierId,
    bool? isActive,
  }) async {
    final whereParts = <String>[];
    final args = <Object?>[];

    if (categoryId != null) {
      whereParts.add('p.category_id = ?');
      args.add(categoryId);
    }
    if (supplierId != null) {
      whereParts.add('p.supplier_id = ?');
      args.add(supplierId);
    }
    if (isActive != null) {
      whereParts.add('p.is_active = ?');
      args.add(isActive ? 1 : 0);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim().toLowerCase()}%';
      whereParts.add(
        '(LOWER(p.name) LIKE ? OR LOWER(p.sku) LIKE ? OR LOWER(COALESCE(p.barcode, "")) LIKE ?)',
      );
      args.addAll([q, q, q]);
    }

    final whereClause = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final rows = await db.rawQuery('''
SELECT p.*, c.name AS category_name, s.name AS supplier_name
FROM products p
INNER JOIN categories c ON c.id = p.category_id
LEFT JOIN suppliers s ON s.id = p.supplier_id
$whereClause
ORDER BY p.name ASC
''', args);

    return rows.map(ProductModel.fromMap).toList();
  }

  /// Cashier-safe POS catalog query (`POS-BR-001`, `POS-BR-002`, `DEC-015`).
  /// Intentionally excludes `purchase_price`.
  Future<List<PosProductItem>> getPosCatalog(
    DatabaseExecutor db, {
    String? search,
    int? categoryId,
  }) async {
    final whereParts = <String>['p.is_active = 1', 'p.stock > 0'];
    final args = <Object?>[];

    if (categoryId != null) {
      whereParts.add('p.category_id = ?');
      args.add(categoryId);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim().toLowerCase()}%';
      whereParts.add(
        '(LOWER(p.name) LIKE ? OR LOWER(p.sku) LIKE ? OR LOWER(COALESCE(p.barcode, "")) LIKE ?)',
      );
      args.addAll([q, q, q]);
    }

    final rows = await db.rawQuery('''
SELECT
  p.id,
  p.category_id,
  c.name AS category_name,
  p.sku,
  p.barcode,
  p.name,
  p.selling_price,
  p.stock,
  p.min_stock
FROM products p
INNER JOIN categories c ON c.id = p.category_id
WHERE ${whereParts.join(' AND ')}
ORDER BY p.name ASC
''', args);

    return rows.map(PosProductItem.fromMap).toList();
  }

  Future<PosProductItem?> findExactPosMatch(
    DatabaseExecutor db,
    String code,
  ) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return null;

    final rows = await db.rawQuery(
      '''
SELECT
  p.id,
  p.category_id,
  c.name AS category_name,
  p.sku,
  p.barcode,
  p.name,
  p.selling_price,
  p.stock,
  p.min_stock
FROM products p
INNER JOIN categories c ON c.id = p.category_id
WHERE p.is_active = 1
  AND p.stock > 0
  AND (LOWER(p.barcode) = LOWER(?) OR LOWER(p.sku) = LOWER(?))
LIMIT 1
''',
      [trimmed, trimmed],
    );

    if (rows.isEmpty) return null;
    return PosProductItem.fromMap(rows.first);
  }

  Future<ProductModel?> findById(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery(
      '''
SELECT p.*, c.name AS category_name, s.name AS supplier_name
FROM products p
INNER JOIN categories c ON c.id = p.category_id
LEFT JOIN suppliers s ON s.id = p.supplier_id
WHERE p.id = ?
LIMIT 1
''',
      [id],
    );
    if (rows.isEmpty) return null;
    return ProductModel.fromMap(rows.first);
  }

  Future<int> create(
    DatabaseExecutor db, {
    required int categoryId,
    int? supplierId,
    required String sku,
    String? barcode,
    required String name,
    String? description,
    required int purchasePrice,
    required int sellingPrice,
    required int stock,
    required int minStock,
    bool isActive = true,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    return db.insert('products', {
      'category_id': categoryId,
      'supplier_id': supplierId,
      'sku': sku,
      'barcode': barcode,
      'name': name,
      'description': description,
      'purchase_price': purchasePrice,
      'selling_price': sellingPrice,
      'stock': stock,
      'min_stock': minStock,
      'is_active': isActive ? 1 : 0,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<void> update(
    DatabaseExecutor db, {
    required int id,
    required int categoryId,
    int? supplierId,
    required String sku,
    String? barcode,
    required String name,
    String? description,
    required int purchasePrice,
    required int sellingPrice,
    required int minStock,
    required bool isActive,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    await db.update(
      'products',
      {
        'category_id': categoryId,
        'supplier_id': supplierId,
        'sku': sku,
        'barcode': barcode,
        'name': name,
        'description': description,
        'purchase_price': purchasePrice,
        'selling_price': sellingPrice,
        'min_stock': minStock,
        'is_active': isActive ? 1 : 0,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateStock(
    DatabaseExecutor db, {
    required int productId,
    required int newStock,
    String? updatedAt,
  }) async {
    await db.update(
      'products',
      {
        'stock': newStock,
        'updated_at': updatedAt ?? DateFormatter.toIsoTimestamp(DateTime.now()),
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  Future<void> setActive(
    DatabaseExecutor db, {
    required int productId,
    required bool isActive,
  }) async {
    await db.update(
      'products',
      {
        'is_active': isActive ? 1 : 0,
        'updated_at': DateFormatter.toIsoTimestamp(DateTime.now()),
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  Future<bool> hasTransactionDetails(DatabaseExecutor db, int productId) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM transaction_details WHERE product_id = ?',
      [productId],
    );
    return (Sqflite.firstIntValue(rows) ?? 0) > 0;
  }

  Future<bool> existsSku(
    DatabaseExecutor db,
    String sku, {
    int? excludeId,
  }) async {
    final rows = await db.rawQuery(
      excludeId == null
          ? 'SELECT COUNT(*) FROM products WHERE LOWER(sku) = LOWER(?)'
          : 'SELECT COUNT(*) FROM products WHERE LOWER(sku) = LOWER(?) AND id != ?',
      excludeId == null ? [sku] : [sku, excludeId],
    );
    return (Sqflite.firstIntValue(rows) ?? 0) > 0;
  }

  Future<bool> existsBarcode(
    DatabaseExecutor db,
    String barcode, {
    int? excludeId,
  }) async {
    final rows = await db.rawQuery(
      excludeId == null
          ? 'SELECT COUNT(*) FROM products WHERE barcode IS NOT NULL AND LOWER(barcode) = LOWER(?)'
          : 'SELECT COUNT(*) FROM products WHERE barcode IS NOT NULL AND LOWER(barcode) = LOWER(?) AND id != ?',
      excludeId == null ? [barcode] : [barcode, excludeId],
    );
    return (Sqflite.firstIntValue(rows) ?? 0) > 0;
  }

  Future<void> delete(DatabaseExecutor db, int productId) async {
    await db.delete('products', where: 'id = ?', whereArgs: [productId]);
  }
}
