import 'package:pos_andro/core/database/app_database.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:pos_andro/features/reports/data/report_models.dart';
import 'package:pos_andro/features/reports/data/report_repository.dart';

class ReportService {
  ReportService({required this._database, required this._reportRepository});

  final AppDatabase _database;
  final ReportRepository _reportRepository;

  Future<DashboardData> getDashboardData(
    UserModel actor, {
    DateTime? referenceDate,
  }) async {
    AuthorizationService.requireCanAccessDashboard(actor);
    final db = await _database.database;
    final metrics = await _reportRepository.getDashboardMetrics(
      db,
      referenceDate: referenceDate,
    );
    final chartPoints = await _reportRepository.getSalesChart(
      db,
      days: 7,
      referenceDate: referenceDate,
    );
    final topProducts = await _reportRepository.getTopSellingProducts(
      db,
      limit: 5,
      referenceDate: referenceDate,
    );
    final recentTransactions = await _reportRepository.getRecentTransactions(
      db,
      limit: 5,
    );

    return DashboardData(
      metrics: metrics,
      chartPoints: chartPoints,
      topProducts: topProducts,
      recentTransactions: recentTransactions,
    );
  }

  Future<SalesReportData> getSalesReport(
    UserModel actor, {
    required String startDate,
    required String endDate,
  }) async {
    AuthorizationService.requireCanViewReports(actor);
    final db = await _database.database;
    return _reportRepository.getSalesReport(
      db,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<ProfitReportData> getProfitReport(
    UserModel actor, {
    required String startDate,
    required String endDate,
  }) async {
    AuthorizationService.requireCanViewReports(actor);
    final db = await _database.database;
    return _reportRepository.getProfitReport(
      db,
      startDate: startDate,
      endDate: endDate,
    );
  }
}
