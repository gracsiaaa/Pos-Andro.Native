import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/app_database.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:pos_andro/features/cash/data/cash_repository.dart';
import 'package:pos_andro/features/cash/data/cash_transaction_model.dart';
import 'package:sqflite/sqflite.dart';

class DailyCashOverview {
  const DailyCashOverview({
    required this.date,
    required this.summary,
    required this.entries,
  });

  final String date;
  final CashDailySummary summary;
  final List<CashTransactionModel> entries;
}

class CashService {
  CashService({required this._database, required this._cashRepository});

  final AppDatabase _database;
  final CashRepository _cashRepository;

  Future<CashTransactionModel> recordIn(
    DatabaseExecutor executor, {
    required int userId,
    required int amount,
    required String description,
    String? referenceType,
    int? referenceId,
    String? date,
    String? timestamp,
  }) async {
    BusinessValidators.requirePositiveCashAmount(amount);
    final cleanDesc = BusinessValidators.requireNonEmpty(
      description,
      'Keterangan kas',
    );
    final effectiveDate = date ?? DateFormatter.toIsoDate(DateTime.now());

    final id = await _cashRepository.insert(
      executor,
      userId: userId,
      type: AppConstants.cashIn,
      amount: amount,
      description: cleanDesc,
      referenceType: referenceType,
      referenceId: referenceId,
      date: effectiveDate,
      timestamp: timestamp,
    );
    return (await _cashRepository.findById(executor, id))!;
  }

  Future<CashTransactionModel> recordOut(
    DatabaseExecutor executor, {
    required int userId,
    required int amount,
    required String description,
    String? referenceType,
    int? referenceId,
    String? date,
    String? timestamp,
  }) async {
    BusinessValidators.requirePositiveCashAmount(amount);
    final cleanDesc = BusinessValidators.requireNonEmpty(
      description,
      'Keterangan kas',
    );
    final effectiveDate = date ?? DateFormatter.toIsoDate(DateTime.now());

    final id = await _cashRepository.insert(
      executor,
      userId: userId,
      type: AppConstants.cashOut,
      amount: amount,
      description: cleanDesc,
      referenceType: referenceType,
      referenceId: referenceId,
      date: effectiveDate,
      timestamp: timestamp,
    );
    return (await _cashRepository.findById(executor, id))!;
  }

  Future<CashTransactionModel> recordManualEntry(
    UserModel actor, {
    required String type,
    required int amount,
    required String description,
    String? date,
  }) async {
    AuthorizationService.requireCanManageCash(actor);
    if (type != AppConstants.cashIn && type != AppConstants.cashOut) {
      throw const ValidationException('Tipe kas harus masuk atau keluar.');
    }
    BusinessValidators.requirePositiveCashAmount(amount);
    final cleanDesc = BusinessValidators.requireNonEmpty(
      description,
      'Keterangan kas',
    );

    final db = await _database.database;
    return type == AppConstants.cashIn
        ? recordIn(
            db,
            userId: actor.id,
            amount: amount,
            description: cleanDesc,
            referenceType: 'manual_entry',
            date: date,
          )
        : recordOut(
            db,
            userId: actor.id,
            amount: amount,
            description: cleanDesc,
            referenceType: 'manual_entry',
            date: date,
          );
  }

  Future<DailyCashOverview> getDailyCash(
    UserModel actor, {
    String? date,
  }) async {
    AuthorizationService.requireCanManageCash(actor);
    final effectiveDate = date ?? DateFormatter.toIsoDate(DateTime.now());
    final db = await _database.database;
    final summary = await _cashRepository.getDailySummary(db, effectiveDate);
    final entries = await _cashRepository.getByDate(db, effectiveDate);
    return DailyCashOverview(
      date: effectiveDate,
      summary: summary,
      entries: entries,
    );
  }
}
