import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/transactions/data/transaction_models.dart';
import 'package:sqflite/sqflite.dart';

class TransactionRepository {
  Future<TransactionModel?> findById(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery(
      '''
SELECT t.*, u.name AS user_name
FROM transactions t
INNER JOIN users u ON u.id = t.user_id
WHERE t.id = ?
LIMIT 1
''',
      [id],
    );
    if (rows.isEmpty) return null;
    return TransactionModel.fromMap(rows.first);
  }

  Future<TransactionModel?> findByCheckoutKey(
    DatabaseExecutor db,
    String checkoutKey,
  ) async {
    final rows = await db.rawQuery(
      '''
SELECT t.*, u.name AS user_name
FROM transactions t
INNER JOIN users u ON u.id = t.user_id
WHERE t.checkout_key = ?
LIMIT 1
''',
      [checkoutKey],
    );
    if (rows.isEmpty) return null;
    return TransactionModel.fromMap(rows.first);
  }

  Future<String> getNextInvoiceNumber(
    DatabaseExecutor db,
    DateTime date,
  ) async {
    final prefix = 'INV-${DateFormatter.toCompactDate(date)}-';
    final rows = await db.rawQuery(
      '''
SELECT invoice_number
FROM transactions
WHERE invoice_number LIKE ?
ORDER BY length(invoice_number) DESC, invoice_number DESC
LIMIT 1
''',
      ['$prefix%'],
    );

    var nextNumber = 1;
    if (rows.isNotEmpty) {
      final lastInvoice = rows.first['invoice_number']! as String;
      final suffix = lastInvoice.substring(prefix.length);
      final parsed = int.tryParse(suffix);
      if (parsed != null) {
        nextNumber = parsed + 1;
      }
    }

    return '$prefix${nextNumber.toString().padLeft(4, '0')}';
  }

  Future<int> insertTransaction(
    DatabaseExecutor db, {
    required int userId,
    required String invoiceNumber,
    String? checkoutKey,
    required String date,
    required int subtotal,
    required int discount,
    required int tax,
    required int total,
    required int paidAmount,
    required int changeAmount,
    required String paymentMethod,
    required String status,
    String? note,
    String? timestamp,
  }) async {
    final ts = timestamp ?? DateFormatter.toIsoTimestamp(DateTime.now());
    return db.insert('transactions', {
      'user_id': userId,
      'invoice_number': invoiceNumber,
      'checkout_key': checkoutKey,
      'date': date,
      'subtotal': subtotal,
      'discount': discount,
      'tax': tax,
      'total': total,
      'paid_amount': paidAmount,
      'change_amount': changeAmount,
      'payment_method': paymentMethod,
      'status': status,
      'note': note,
      'created_at': ts,
      'updated_at': ts,
    });
  }

  Future<int> insertDetail(
    DatabaseExecutor db, {
    required int transactionId,
    required int productId,
    required String productName,
    required int quantity,
    required int unitPrice,
    required int purchasePrice,
    required int discount,
    required int subtotal,
    String? timestamp,
  }) async {
    final ts = timestamp ?? DateFormatter.toIsoTimestamp(DateTime.now());
    return db.insert('transaction_details', {
      'transaction_id': transactionId,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'unit_price': unitPrice,
      'purchase_price': purchasePrice,
      'discount': discount,
      'subtotal': subtotal,
      'created_at': ts,
      'updated_at': ts,
    });
  }

  Future<void> updateStatus(
    DatabaseExecutor db, {
    required int transactionId,
    required String status,
    String? timestamp,
  }) async {
    await db.update(
      'transactions',
      {
        'status': status,
        'updated_at': timestamp ?? DateFormatter.toIsoTimestamp(DateTime.now()),
      },
      where: 'id = ?',
      whereArgs: [transactionId],
    );
  }

  Future<List<TransactionDetailModel>> getDetails(
    DatabaseExecutor db,
    int transactionId,
  ) async {
    final rows = await db.query(
      'transaction_details',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
      orderBy: 'id ASC',
    );
    return rows.map(TransactionDetailModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getHistory(
    DatabaseExecutor db, {
    int? userId,
    String? date,
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    final whereParts = <String>[];
    final args = <Object?>[];

    if (userId != null) {
      whereParts.add('t.user_id = ?');
      args.add(userId);
    }
    if (date != null && date.isNotEmpty) {
      whereParts.add('t.date = ?');
      args.add(date);
    }
    if (status != null && status.isNotEmpty) {
      whereParts.add('t.status = ?');
      args.add(status);
    }

    final whereClause = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final rows = await db.rawQuery(
      '''
SELECT t.*, u.name AS user_name
FROM transactions t
INNER JOIN users u ON u.id = t.user_id
$whereClause
ORDER BY t.date DESC, t.id DESC
LIMIT ? OFFSET ?
''',
      [...args, limit, offset],
    );

    return rows.map(TransactionModel.fromMap).toList();
  }
}
