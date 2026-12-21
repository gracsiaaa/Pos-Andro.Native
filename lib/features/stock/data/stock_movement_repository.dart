import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/stock/data/stock_movement_model.dart';
import 'package:sqflite/sqflite.dart';

class StockMovementRepository {
  Future<int> insert(
    DatabaseExecutor db, {
    required int productId,
    required int userId,
    required String type,
    required int quantity,
    required int stockBefore,
    required int stockAfter,
    String? referenceType,
    int? referenceId,
    String? note,
    String? timestamp,
  }) async {
    final ts = timestamp ?? DateFormatter.toIsoTimestamp(DateTime.now());
    return db.insert('stock_movements', {
      'product_id': productId,
      'user_id': userId,
      'type': type,
      'quantity': quantity,
      'stock_before': stockBefore,
      'stock_after': stockAfter,
      'reference_type': referenceType,
      'reference_id': referenceId,
      'note': note,
      'created_at': ts,
      'updated_at': ts,
    });
  }

  Future<StockMovementModel?> findById(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery(
      '''
SELECT sm.*, p.name AS product_name, u.name AS user_name
FROM stock_movements sm
INNER JOIN products p ON p.id = sm.product_id
INNER JOIN users u ON u.id = sm.user_id
WHERE sm.id = ?
LIMIT 1
''',
      [id],
    );
    if (rows.isEmpty) return null;
    return StockMovementModel.fromMap(rows.first);
  }

  Future<List<StockMovementModel>> getMovements(
    DatabaseExecutor db, {
    int? productId,
    String? type,
    String? startDate,
    String? endDate,
    int limit = 100,
  }) async {
    final whereParts = <String>[];
    final args = <Object?>[];

    if (productId != null) {
      whereParts.add('sm.product_id = ?');
      args.add(productId);
    }
    if (type != null && type.isNotEmpty) {
      whereParts.add('sm.type = ?');
      args.add(type);
    }
    if (startDate != null && startDate.isNotEmpty) {
      whereParts.add('substr(sm.created_at, 1, 10) >= ?');
      args.add(startDate);
    }
    if (endDate != null && endDate.isNotEmpty) {
      whereParts.add('substr(sm.created_at, 1, 10) <= ?');
      args.add(endDate);
    }

    final whereClause = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final rows = await db.rawQuery(
      '''
SELECT sm.*, p.name AS product_name, u.name AS user_name
FROM stock_movements sm
INNER JOIN products p ON p.id = sm.product_id
INNER JOIN users u ON u.id = sm.user_id
$whereClause
ORDER BY sm.id DESC
LIMIT ?
''',
      [...args, limit],
    );

    return rows.map(StockMovementModel.fromMap).toList();
  }
}
