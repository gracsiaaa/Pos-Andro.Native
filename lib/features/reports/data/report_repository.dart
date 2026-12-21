import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/reports/data/report_models.dart';
import 'package:sqflite/sqflite.dart';

class ReportRepository {
  Future<DashboardMetrics> getDashboardMetrics(
    DatabaseExecutor db, {
    DateTime? referenceDate,
  }) async {
    final now = referenceDate ?? DateTime.now();
    final today = DateFormatter.toIsoDate(now);
    final monthStart = DateFormatter.toIsoDate(DateTime(now.year, now.month));

    final todayTxRows = await db.rawQuery(
      '''
SELECT
  COALESCE(SUM(total), 0) AS today_sales,
  COUNT(*) AS today_transactions
FROM transactions
WHERE date = ? AND status = ?
''',
      [today, AppConstants.statusCompleted],
    );

    final todayProfitRows = await db.rawQuery(
      '''
SELECT
  COALESCE(SUM(td.subtotal - (td.purchase_price * td.quantity)), 0) AS today_profit
FROM transaction_details td
INNER JOIN transactions t ON t.id = td.transaction_id
WHERE t.date = ? AND t.status = ?
''',
      [today, AppConstants.statusCompleted],
    );

    final monthTxRows = await db.rawQuery(
      '''
SELECT
  COALESCE(SUM(total), 0) AS month_sales,
  COUNT(*) AS month_transactions
FROM transactions
WHERE date >= ? AND date <= ? AND status = ?
''',
      [monthStart, today, AppConstants.statusCompleted],
    );

    final stockRows = await db.rawQuery('''
SELECT
  COALESCE(SUM(CASE WHEN stock > 0 AND stock <= min_stock THEN 1 ELSE 0 END), 0) AS low_stock_count,
  COALESCE(SUM(CASE WHEN stock <= 0 THEN 1 ELSE 0 END), 0) AS out_of_stock_count
FROM products
WHERE is_active = 1
''');

    final cashRows = await db.rawQuery(
      '''
SELECT
  COALESCE(SUM(CASE WHEN type = ? THEN amount ELSE 0 END), 0) AS cash_in,
  COALESCE(SUM(CASE WHEN type = ? THEN amount ELSE 0 END), 0) AS cash_out
FROM cash_transactions
WHERE date = ?
''',
      [AppConstants.cashIn, AppConstants.cashOut, today],
    );

    final todayCashIn = (cashRows.first['cash_in'] as int?) ?? 0;
    final todayCashOut = (cashRows.first['cash_out'] as int?) ?? 0;

    return DashboardMetrics(
      todaySales: (todayTxRows.first['today_sales'] as int?) ?? 0,
      todayTransactions: (todayTxRows.first['today_transactions'] as int?) ?? 0,
      todayProfit: (todayProfitRows.first['today_profit'] as int?) ?? 0,
      lowStockCount: (stockRows.first['low_stock_count'] as int?) ?? 0,
      outOfStockCount: (stockRows.first['out_of_stock_count'] as int?) ?? 0,
      todayCashIn: todayCashIn,
      todayCashOut: todayCashOut,
      todayCashBalance: todayCashIn - todayCashOut,
      monthSales: (monthTxRows.first['month_sales'] as int?) ?? 0,
      monthTransactions: (monthTxRows.first['month_transactions'] as int?) ?? 0,
    );
  }

  Future<List<SalesChartPoint>> getSalesChart(
    DatabaseExecutor db, {
    int days = 7,
    DateTime? referenceDate,
  }) async {
    final now = referenceDate ?? DateTime.now();
    final endDay = DateTime(now.year, now.month, now.day);
    final startDay = endDay.subtract(Duration(days: days - 1));
    final startDate = DateFormatter.toIsoDate(startDay);
    final endDate = DateFormatter.toIsoDate(endDay);

    final salesRows = await db.rawQuery(
      '''
SELECT
  date,
  COALESCE(SUM(total), 0) AS sales
FROM transactions
WHERE date >= ? AND date <= ? AND status = ?
GROUP BY date
''',
      [startDate, endDate, AppConstants.statusCompleted],
    );

    final profitRows = await db.rawQuery(
      '''
SELECT
  t.date AS date,
  COALESCE(SUM(td.subtotal - (td.purchase_price * td.quantity)), 0) AS profit
FROM transaction_details td
INNER JOIN transactions t ON t.id = td.transaction_id
WHERE t.date >= ? AND t.date <= ? AND t.status = ?
GROUP BY t.date
''',
      [startDate, endDate, AppConstants.statusCompleted],
    );

    final salesByDate = <String, int>{
      for (final row in salesRows)
        row['date']! as String: (row['sales'] as int?) ?? 0,
    };
    final profitByDate = <String, int>{
      for (final row in profitRows)
        row['date']! as String: (row['profit'] as int?) ?? 0,
    };

    return List<SalesChartPoint>.generate(days, (index) {
      final d = startDay.add(Duration(days: index));
      final iso = DateFormatter.toIsoDate(d);
      return SalesChartPoint(
        date: iso,
        label: DateFormatter.formatShortDayMonth(d),
        sales: salesByDate[iso] ?? 0,
        profit: profitByDate[iso] ?? 0,
      );
    });
  }

  Future<List<TopSellingProduct>> getTopSellingProducts(
    DatabaseExecutor db, {
    int limit = 5,
    DateTime? referenceDate,
  }) async {
    final now = referenceDate ?? DateTime.now();
    final monthStart = DateFormatter.toIsoDate(DateTime(now.year, now.month));
    final today = DateFormatter.toIsoDate(now);

    final rows = await db.rawQuery(
      '''
SELECT
  td.product_id,
  td.product_name,
  COALESCE(SUM(td.quantity), 0) AS total_quantity,
  COALESCE(SUM(td.subtotal), 0) AS total_revenue
FROM transaction_details td
INNER JOIN transactions t ON t.id = td.transaction_id
WHERE t.date >= ? AND t.date <= ? AND t.status = ?
GROUP BY td.product_id, td.product_name
ORDER BY total_quantity DESC, total_revenue DESC
LIMIT ?
''',
      [monthStart, today, AppConstants.statusCompleted, limit],
    );

    return rows
        .map(
          (row) => TopSellingProduct(
            productId: row['product_id']! as int,
            productName: row['product_name']! as String,
            totalQuantity: (row['total_quantity'] as int?) ?? 0,
            totalRevenue: (row['total_revenue'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<List<RecentTransactionSummary>> getRecentTransactions(
    DatabaseExecutor db, {
    int limit = 5,
  }) async {
    final rows = await db.rawQuery(
      '''
SELECT
  t.id,
  t.invoice_number,
  u.name AS cashier_name,
  t.total,
  t.payment_method,
  t.status,
  t.created_at
FROM transactions t
INNER JOIN users u ON u.id = t.user_id
ORDER BY t.date DESC, t.id DESC
LIMIT ?
''',
      [limit],
    );

    return rows
        .map(
          (row) => RecentTransactionSummary(
            id: row['id']! as int,
            invoiceNumber: row['invoice_number']! as String,
            cashierName: row['cashier_name']! as String,
            total: row['total']! as int,
            paymentMethod: row['payment_method']! as String,
            status: row['status']! as String,
            createdAt: row['created_at']! as String,
          ),
        )
        .toList();
  }

  Future<SalesReportData> getSalesReport(
    DatabaseExecutor db, {
    required String startDate,
    required String endDate,
  }) async {
    final summaryRows = await db.rawQuery(
      '''
SELECT
  COALESCE(SUM(total), 0) AS total_sales,
  COALESCE(SUM(discount), 0) AS total_discount,
  COUNT(*) AS transaction_count
FROM transactions
WHERE date >= ? AND date <= ? AND status = ?
''',
      [startDate, endDate, AppConstants.statusCompleted],
    );

    final methodRows = await db.rawQuery(
      '''
SELECT
  payment_method,
  COUNT(*) AS transaction_count,
  COALESCE(SUM(total), 0) AS total_amount
FROM transactions
WHERE date >= ? AND date <= ? AND status = ?
GROUP BY payment_method
ORDER BY total_amount DESC
''',
      [startDate, endDate, AppConstants.statusCompleted],
    );

    final dailyRows = await db.rawQuery(
      '''
SELECT
  date,
  COUNT(*) AS transaction_count,
  COALESCE(SUM(total), 0) AS total_sales
FROM transactions
WHERE date >= ? AND date <= ? AND status = ?
GROUP BY date
ORDER BY date ASC
''',
      [startDate, endDate, AppConstants.statusCompleted],
    );

    final totalSales = (summaryRows.first['total_sales'] as int?) ?? 0;
    final totalDiscount = (summaryRows.first['total_discount'] as int?) ?? 0;
    final txCount = (summaryRows.first['transaction_count'] as int?) ?? 0;

    return SalesReportData(
      startDate: startDate,
      endDate: endDate,
      totalSales: totalSales,
      totalDiscount: totalDiscount,
      transactionCount: txCount,
      averageOrderValue: txCount > 0 ? totalSales ~/ txCount : 0,
      byPaymentMethod: methodRows
          .map(
            (r) => PaymentMethodSummary(
              paymentMethod: r['payment_method']! as String,
              transactionCount: (r['transaction_count'] as int?) ?? 0,
              totalAmount: (r['total_amount'] as int?) ?? 0,
            ),
          )
          .toList(),
      dailyBreakdown: dailyRows
          .map(
            (r) => DailySalesPoint(
              date: r['date']! as String,
              transactionCount: (r['transaction_count'] as int?) ?? 0,
              totalSales: (r['total_sales'] as int?) ?? 0,
            ),
          )
          .toList(),
    );
  }

  /// Uses historical snapshot columns `td.subtotal`, `td.purchase_price`, and `td.quantity`
  /// per `REPORT-BR-003`.
  Future<ProfitReportData> getProfitReport(
    DatabaseExecutor db, {
    required String startDate,
    required String endDate,
  }) async {
    final rows = await db.rawQuery(
      '''
SELECT
  td.product_id,
  td.product_name,
  COALESCE(SUM(td.quantity), 0) AS quantity_sold,
  COALESCE(SUM(td.subtotal), 0) AS revenue,
  COALESCE(SUM(td.purchase_price * td.quantity), 0) AS cogs,
  COALESCE(SUM(td.subtotal - (td.purchase_price * td.quantity)), 0) AS gross_profit
FROM transaction_details td
INNER JOIN transactions t ON t.id = td.transaction_id
WHERE t.date >= ? AND t.date <= ? AND t.status = ?
GROUP BY td.product_id, td.product_name
ORDER BY gross_profit DESC, revenue DESC
''',
      [startDate, endDate, AppConstants.statusCompleted],
    );

    var totalRevenue = 0;
    var totalCogs = 0;
    var grossProfit = 0;
    final items = <ProfitReportItem>[];

    for (final row in rows) {
      final rev = (row['revenue'] as int?) ?? 0;
      final cogs = (row['cogs'] as int?) ?? 0;
      final profit = (row['gross_profit'] as int?) ?? 0;
      totalRevenue += rev;
      totalCogs += cogs;
      grossProfit += profit;
      items.add(
        ProfitReportItem(
          productId: row['product_id']! as int,
          productName: row['product_name']! as String,
          quantitySold: (row['quantity_sold'] as int?) ?? 0,
          revenue: rev,
          cogs: cogs,
          grossProfit: profit,
        ),
      );
    }

    final marginPercent = totalRevenue > 0
        ? (grossProfit / totalRevenue) * 100
        : 0.0;

    return ProfitReportData(
      startDate: startDate,
      endDate: endDate,
      totalRevenue: totalRevenue,
      totalCogs: totalCogs,
      grossProfit: grossProfit,
      marginPercent: marginPercent,
      items: items,
    );
  }
}
