class DashboardMetrics {
  const DashboardMetrics({
    required this.todaySales,
    required this.todayTransactions,
    required this.todayProfit,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.todayCashIn,
    required this.todayCashOut,
    required this.todayCashBalance,
    required this.monthSales,
    required this.monthTransactions,
  });

  final int todaySales;
  final int todayTransactions;
  final int todayProfit;
  final int lowStockCount;
  final int outOfStockCount;
  final int todayCashIn;
  final int todayCashOut;
  final int todayCashBalance;
  final int monthSales;
  final int monthTransactions;
}

class SalesChartPoint {
  const SalesChartPoint({
    required this.date,
    required this.label,
    required this.sales,
    required this.profit,
  });

  final String date;
  final String label;
  final int sales;
  final int profit;
}

class TopSellingProduct {
  const TopSellingProduct({
    required this.productId,
    required this.productName,
    required this.totalQuantity,
    required this.totalRevenue,
  });

  final int productId;
  final String productName;
  final int totalQuantity;
  final int totalRevenue;
}

class RecentTransactionSummary {
  const RecentTransactionSummary({
    required this.id,
    required this.invoiceNumber,
    required this.cashierName,
    required this.total,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
  });

  final int id;
  final String invoiceNumber;
  final String cashierName;
  final int total;
  final String paymentMethod;
  final String status;
  final String createdAt;
}

class DashboardData {
  const DashboardData({
    required this.metrics,
    required this.chartPoints,
    required this.topProducts,
    required this.recentTransactions,
  });

  final DashboardMetrics metrics;
  final List<SalesChartPoint> chartPoints;
  final List<TopSellingProduct> topProducts;
  final List<RecentTransactionSummary> recentTransactions;
}

class PaymentMethodSummary {
  const PaymentMethodSummary({
    required this.paymentMethod,
    required this.transactionCount,
    required this.totalAmount,
  });

  final String paymentMethod;
  final int transactionCount;
  final int totalAmount;
}

class DailySalesPoint {
  const DailySalesPoint({
    required this.date,
    required this.transactionCount,
    required this.totalSales,
  });

  final String date;
  final int transactionCount;
  final int totalSales;
}

class SalesReportData {
  const SalesReportData({
    required this.startDate,
    required this.endDate,
    required this.totalSales,
    required this.totalDiscount,
    required this.transactionCount,
    required this.averageOrderValue,
    required this.byPaymentMethod,
    required this.dailyBreakdown,
  });

  final String startDate;
  final String endDate;
  final int totalSales;
  final int totalDiscount;
  final int transactionCount;
  final int averageOrderValue;
  final List<PaymentMethodSummary> byPaymentMethod;
  final List<DailySalesPoint> dailyBreakdown;
}

class ProfitReportItem {
  const ProfitReportItem({
    required this.productId,
    required this.productName,
    required this.quantitySold,
    required this.revenue,
    required this.cogs,
    required this.grossProfit,
  });

  final int productId;
  final String productName;
  final int quantitySold;
  final int revenue;
  final int cogs;
  final int grossProfit;
}

class ProfitReportData {
  const ProfitReportData({
    required this.startDate,
    required this.endDate,
    required this.totalRevenue,
    required this.totalCogs,
    required this.grossProfit,
    required this.marginPercent,
    required this.items,
  });

  final String startDate;
  final String endDate;
  final int totalRevenue;
  final int totalCogs;
  final int grossProfit;
  final double marginPercent;
  final List<ProfitReportItem> items;
}
