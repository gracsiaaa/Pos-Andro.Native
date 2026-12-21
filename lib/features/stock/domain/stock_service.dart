import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/app_database.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:pos_andro/features/products/data/product_repository.dart';
import 'package:pos_andro/features/stock/data/stock_movement_model.dart';
import 'package:pos_andro/features/stock/data/stock_movement_repository.dart';
import 'package:sqflite/sqflite.dart';

class StockService {
  StockService({
    required this._database,
    required this._productRepository,
    required this._movementRepository,
  });

  final AppDatabase _database;
  final ProductRepository _productRepository;
  final StockMovementRepository _movementRepository;

  /// Decrements product stock inside an existing [executor] (`txn`) (`STOCK-BR-001`, `MOB-BR-005`).
  Future<StockMovementModel> decrementStock(
    DatabaseExecutor executor, {
    required int productId,
    required int quantity,
    required int userId,
    String? referenceType,
    int? referenceId,
    String? note,
    String? timestamp,
  }) async {
    BusinessValidators.requirePositiveQuantity(quantity);

    final product = await _productRepository.findById(executor, productId);
    if (product == null) {
      throw const NotFoundException('Produk tidak ditemukan.');
    }
    if (!product.isActive) {
      throw ValidationException('Produk "${product.name}" sedang nonaktif.');
    }
    if (product.stock < quantity) {
      throw InsufficientStockException(
        'Stok "${product.name}" tidak mencukupi (tersedia: ${product.stock}).',
      );
    }

    final stockBefore = product.stock;
    final stockAfter = stockBefore - quantity;

    await _productRepository.updateStock(
      executor,
      productId: productId,
      newStock: stockAfter,
      updatedAt: timestamp,
    );

    final movementId = await _movementRepository.insert(
      executor,
      productId: productId,
      userId: userId,
      type: AppConstants.stockOut,
      quantity: quantity,
      stockBefore: stockBefore,
      stockAfter: stockAfter,
      referenceType: referenceType,
      referenceId: referenceId,
      note: note,
      timestamp: timestamp,
    );

    return (await _movementRepository.findById(executor, movementId))!;
  }

  /// Increments product stock inside an existing [executor] (`txn`) (`STOCK-BR-002`).
  Future<StockMovementModel> incrementStock(
    DatabaseExecutor executor, {
    required int productId,
    required int quantity,
    required int userId,
    String type = AppConstants.stockIn,
    String? referenceType,
    int? referenceId,
    String? note,
    String? timestamp,
  }) async {
    BusinessValidators.requirePositiveQuantity(quantity);

    final product = await _productRepository.findById(executor, productId);
    if (product == null) {
      throw const NotFoundException('Produk tidak ditemukan.');
    }

    final stockBefore = product.stock;
    final stockAfter = stockBefore + quantity;

    await _productRepository.updateStock(
      executor,
      productId: productId,
      newStock: stockAfter,
      updatedAt: timestamp,
    );

    final movementId = await _movementRepository.insert(
      executor,
      productId: productId,
      userId: userId,
      type: type,
      quantity: quantity,
      stockBefore: stockBefore,
      stockAfter: stockAfter,
      referenceType: referenceType,
      referenceId: referenceId,
      note: note,
      timestamp: timestamp,
    );

    return (await _movementRepository.findById(executor, movementId))!;
  }

  /// Manual stock adjustment in an atomic SQLite transaction (`STOCK-BR-003`, `MOB-BR-008`).
  Future<StockMovementModel> adjustStock(
    UserModel actor, {
    required int productId,
    required int newStock,
    String? note,
  }) async {
    AuthorizationService.requireCanManageStock(actor);
    if (newStock < 0) {
      throw const ValidationException('Stok baru tidak boleh kurang dari nol.');
    }

    final db = await _database.database;
    return db.transaction((txn) async {
      final product = await _productRepository.findById(txn, productId);
      if (product == null) {
        throw const NotFoundException('Produk tidak ditemukan.');
      }

      final stockBefore = product.stock;
      if (newStock == stockBefore) {
        throw const ValidationException('Stok baru sama dengan stok saat ini.');
      }

      final diff = (newStock - stockBefore).abs();
      final type = newStock > stockBefore
          ? AppConstants.stockIn
          : AppConstants.stockAdjustment;

      await _productRepository.updateStock(
        txn,
        productId: productId,
        newStock: newStock,
      );

      final movementId = await _movementRepository.insert(
        txn,
        productId: productId,
        userId: actor.id,
        type: type,
        quantity: diff,
        stockBefore: stockBefore,
        stockAfter: newStock,
        referenceType: 'manual_adjustment',
        referenceId: productId,
        note: note?.trim().isEmpty ?? true
            ? 'Penyesuaian stok manual'
            : note!.trim(),
      );

      return (await _movementRepository.findById(txn, movementId))!;
    });
  }

  Future<List<StockMovementModel>> getMovements(
    UserModel actor, {
    int? productId,
    String? type,
    String? startDate,
    String? endDate,
  }) async {
    AuthorizationService.requireCanManageStock(actor);
    final db = await _database.database;
    return _movementRepository.getMovements(
      db,
      productId: productId,
      type: type,
      startDate: startDate,
      endDate: endDate,
    );
  }
}
