import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/cash/data/cash_transaction_model.dart';
import 'package:sqflite/sqflite.dart';

class CashDailySummary {
  const CashDailySummary({
    required this.cashIn,
    required this.cashOut,
    required this.balance,
  });

  final int cashIn;
  final int cashOut;
  final int balance;
}

class CashRepository {
  Future<int> insert(
    DatabaseExecutor db, {
    required int userId,
    required String type,
    required int amount,
    required String description,
    String? referenceType,
    int? referenceId,
    required String date,
    String? timestamp,
  }) async {
    final ts = timestamp ?? DateFormatter.toIsoTimestamp(DateTime.now());
    return db.insert('cash_transactions', {
      'user_id': userId,
      'type': type,
      'amount': amount,
      'description': description,
      'reference_type': referenceType,
      'reference_id': referenceId,
      'date': date,
      'created_at': ts,
      'updated_at': ts,
    });
  }

  Future<CashTransactionModel?> findById(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery(
      '''
SELECT ct.*, u.name AS user_name
FROM cash_transactions ct
INNER JOIN users u ON u.id = ct.user_id
WHERE ct.id = ?
LIMIT 1
''',
      [id],
    );
    if (rows.isEmpty) return null;
    return CashTransactionModel.fromMap(rows.first);
  }

  Future<List<CashTransactionModel>> getByDate(
    DatabaseExecutor db,
    String date,
  ) async {
    final rows = await db.rawQuery(
      '''
SELECT ct.*, u.name AS user_name
FROM cash_transactions ct
INNER JOIN users u ON u.id = ct.user_id
WHERE ct.date = ?
ORDER BY ct.id DESC
''',
      [date],
    );
    return rows.map(CashTransactionModel.fromMap).toList();
  }

  Future<CashDailySummary> getDailySummary(
    DatabaseExecutor db,
    String date,
  ) async {
    final rows = await db.rawQuery(
      '''
SELECT
  COALESCE(SUM(CASE WHEN type = ? THEN amount ELSE 0 END), 0) AS cash_in,
  COALESCE(SUM(CASE WHEN type = ? THEN amount ELSE 0 END), 0) AS cash_out
FROM cash_transactions
WHERE date = ?
''',
      [AppConstants.cashIn, AppConstants.cashOut, date],
    );
    final row = rows.first;
    final cashIn = (row['cash_in'] as int?) ?? 0;
    final cashOut = (row['cash_out'] as int?) ?? 0;
    return CashDailySummary(
      cashIn: cashIn,
      cashOut: cashOut,
      balance: cashIn - cashOut,
    );
  }
}
