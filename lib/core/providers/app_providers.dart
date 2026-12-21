import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/database/app_database.dart';
import 'package:pos_andro/features/auth/data/session_storage.dart';
import 'package:pos_andro/features/auth/data/user_repository.dart';
import 'package:pos_andro/features/auth/domain/auth_service.dart';
import 'package:pos_andro/features/cash/data/cash_repository.dart';
import 'package:pos_andro/features/cash/domain/cash_service.dart';
import 'package:pos_andro/features/categories/data/category_repository.dart';
import 'package:pos_andro/features/products/data/product_repository.dart';
import 'package:pos_andro/features/products/domain/product_service.dart';
import 'package:pos_andro/features/reports/data/report_repository.dart';
import 'package:pos_andro/features/reports/domain/report_service.dart';
import 'package:pos_andro/features/stock/data/stock_movement_repository.dart';
import 'package:pos_andro/features/stock/domain/stock_service.dart';
import 'package:pos_andro/features/suppliers/data/supplier_repository.dart';
import 'package:pos_andro/features/transactions/data/transaction_repository.dart';
import 'package:pos_andro/features/transactions/domain/transaction_service.dart';
import 'package:pos_andro/features/users/domain/user_service.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});

final sessionStorageProvider = Provider<SessionStorage>((ref) {
  return SessionStorage();
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository();
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository();
});

final supplierRepositoryProvider = Provider<SupplierRepository>((ref) {
  return SupplierRepository();
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository();
});

final stockMovementRepositoryProvider = Provider<StockMovementRepository>((
  ref,
) {
  return StockMovementRepository();
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository();
});

final cashRepositoryProvider = Provider<CashRepository>((ref) {
  return CashRepository();
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository();
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    database: ref.watch(appDatabaseProvider),
    userRepository: ref.watch(userRepositoryProvider),
    sessionStorage: ref.watch(sessionStorageProvider),
  );
});

final userServiceProvider = Provider<UserService>((ref) {
  return UserService(
    database: ref.watch(appDatabaseProvider),
    userRepository: ref.watch(userRepositoryProvider),
  );
});

final stockServiceProvider = Provider<StockService>((ref) {
  return StockService(
    database: ref.watch(appDatabaseProvider),
    productRepository: ref.watch(productRepositoryProvider),
    movementRepository: ref.watch(stockMovementRepositoryProvider),
  );
});

final productServiceProvider = Provider<ProductService>((ref) {
  return ProductService(
    database: ref.watch(appDatabaseProvider),
    productRepository: ref.watch(productRepositoryProvider),
    categoryRepository: ref.watch(categoryRepositoryProvider),
    supplierRepository: ref.watch(supplierRepositoryProvider),
    movementRepository: ref.watch(stockMovementRepositoryProvider),
  );
});

final cashServiceProvider = Provider<CashService>((ref) {
  return CashService(
    database: ref.watch(appDatabaseProvider),
    cashRepository: ref.watch(cashRepositoryProvider),
  );
});

final transactionServiceProvider = Provider<TransactionService>((ref) {
  return TransactionService(
    database: ref.watch(appDatabaseProvider),
    userRepository: ref.watch(userRepositoryProvider),
    productRepository: ref.watch(productRepositoryProvider),
    transactionRepository: ref.watch(transactionRepositoryProvider),
    stockService: ref.watch(stockServiceProvider),
    cashService: ref.watch(cashServiceProvider),
  );
});

final reportServiceProvider = Provider<ReportService>((ref) {
  return ReportService(
    database: ref.watch(appDatabaseProvider),
    reportRepository: ref.watch(reportRepositoryProvider),
  );
});
