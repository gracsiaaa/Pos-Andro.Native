import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/app_database.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/auth/data/user_repository.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:pos_andro/features/cash/domain/cash_service.dart';
import 'package:pos_andro/features/products/data/product_model.dart';
import 'package:pos_andro/features/products/data/product_repository.dart';
import 'package:pos_andro/features/stock/domain/stock_service.dart';
import 'package:pos_andro/features/transactions/data/transaction_models.dart';
import 'package:pos_andro/features/transactions/data/transaction_repository.dart';

class _PreparedLineItem {
  const _PreparedLineItem({
    required this.product,
    required this.quantity,
    required this.discount,
    required this.subtotal,
  });

  final ProductModel product;
  final int quantity;
  final int discount;
  final int subtotal;
}

class TransactionService {
  TransactionService({
    required this._database,
    required this._userRepository,
    required this._productRepository,
    required this._transactionRepository,
    required this._stockService,
    required this._cashService,
  });

  final AppDatabase _database;
  final UserRepository _userRepository;
  final ProductRepository _productRepository;
  final TransactionRepository _transactionRepository;
  final StockService _stockService;
  final CashService _cashService;

  /// Processes POS checkout atomically in a single SQLite transaction (`POS-BR-003`–`012`, `MOB-BR-001`–`008`).
  Future<TransactionWithDetails> processTransaction(
    UserModel actor, {
    required List<CheckoutItemInput> items,
    required int paidAmount,
    String paymentMethod = AppConstants.paymentCash,
    int discount = 0,
    int tax = 0,
    String? note,
    String? checkoutKey,
    bool enforceMobileUiMethods = true,
    DateTime? timestamp,
  }) async {
    AuthorizationService.requireCanAccessPos(actor);
    if (items.isEmpty) {
      throw const ValidationException(
        'Keranjang transaksi tidak boleh kosong.',
      );
    }

    BusinessValidators.requireNonNegativeMoney(paidAmount, 'Nominal bayar');
    BusinessValidators.requireNonNegativeMoney(discount, 'Diskon transaksi');
    BusinessValidators.requireNonNegativeMoney(tax, 'Pajak');
    BusinessValidators.requireValidPaymentMethod(
      paymentMethod,
      mobileUiOnly: enforceMobileUiMethods,
    );

    final effectiveTime = timestamp ?? DateTime.now();
    final isoDate = DateFormatter.toIsoDate(effectiveTime);
    final isoTs = DateFormatter.toIsoTimestamp(effectiveTime);

    final db = await _database.database;
    return db.transaction((txn) async {
      // Re-validate actor active status in DB (`AUTH-BR-001`, `MOB-BR-003`).
      final freshActor = await _userRepository.findByIdWithRole(txn, actor.id);
      if (freshActor == null || !freshActor.isActive) {
        throw const AuthenticationException('Akun Anda telah dinonaktifkan.');
      }

      AuthorizationService.requireCanAccessPos(freshActor);

      // Idempotent duplicate checkout guard (`DEC-020`, `MOB-BR-006`).
      final normalizedKey = checkoutKey?.trim();
      if (normalizedKey != null && normalizedKey.isNotEmpty) {
        final existing = await _transactionRepository.findByCheckoutKey(
          txn,
          normalizedKey,
        );
        if (existing != null) {
          throw DuplicateCheckoutException(
            'Transaksi sudah diproses (${existing.invoiceNumber}).',
            existing.invoiceNumber,
          );
        }
      }

      // Consolidate same-product lines so stock checks are exact across duplicate entries.
      final quotedPrices = <int, int>{};
      final mergedQtyByProduct = <int, int>{};
      final mergedDiscountByProduct = <int, int>{};
      for (final item in items) {
        BusinessValidators.requirePositiveQuantity(item.quantity);
        BusinessValidators.requireNonNegativeMoney(
          item.discount,
          'Diskon item',
        );
        final quote = item.expectedUnitPrice;
        if (quote != null) {
          if (quotedPrices.putIfAbsent(item.productId, () => quote) != quote) {
            throw const ValidationException('Harga produk tidak konsisten.');
          }
        }
        mergedQtyByProduct[item.productId] =
            (mergedQtyByProduct[item.productId] ?? 0) + item.quantity;
        mergedDiscountByProduct[item.productId] =
            (mergedDiscountByProduct[item.productId] ?? 0) + item.discount;
      }

      final preparedLines = <_PreparedLineItem>[];
      var subtotal = 0;

      for (final entry in mergedQtyByProduct.entries) {
        final productId = entry.key;
        final quantity = entry.value;
        final itemDiscount = mergedDiscountByProduct[productId] ?? 0;

        final product = await _productRepository.findById(txn, productId);
        if (product == null) {
          throw const NotFoundException(
            'Produk pada keranjang tidak ditemukan.',
          );
        }
        if (!product.isActive) {
          throw ValidationException(
            'Produk "${product.name}" sedang nonaktif.',
          );
        }
        final quote = quotedPrices[productId];
        if (quote != null && quote != product.sellingPrice) {
          throw ValidationException(
            'Harga ${product.name} berubah. Hapus produk dari keranjang dan tambahkan kembali.',
          );
        }
        if (product.stock < quantity) {
          throw InsufficientStockException(
            'Stok "${product.name}" tidak mencukupi (tersedia: ${product.stock}).',
          );
        }

        final grossItem = product.sellingPrice * quantity;
        BusinessValidators.requireDiscountWithinLimit(
          itemDiscount,
          grossItem,
          'Diskon item ${product.name}',
        );
        final itemSubtotal = grossItem - itemDiscount;
        subtotal += itemSubtotal;

        preparedLines.add(
          _PreparedLineItem(
            product: product,
            quantity: quantity,
            discount: itemDiscount,
            subtotal: itemSubtotal,
          ),
        );
      }

      BusinessValidators.requireDiscountWithinLimit(
        discount,
        subtotal,
        'Diskon transaksi',
      );
      final total = subtotal - discount + tax;
      if (total <= 0) {
        throw const ValidationException(
          'Total tagihan harus lebih besar dari nol.',
        );
      }

      final changeAmount = paidAmount - total;
      if (changeAmount < 0) {
        throw const ValidationException(
          'Nominal pembayaran kurang dari total tagihan.',
        );
      }
      if (paymentMethod != AppConstants.paymentCash && paidAmount != total) {
        throw const ValidationException(
          'Pembayaran non-tunai harus bernilai pas sesuai total tagihan.',
        );
      }

      final invoiceNumber = await _transactionRepository.getNextInvoiceNumber(
        txn,
        effectiveTime,
      );

      final txId = await _transactionRepository.insertTransaction(
        txn,
        userId: freshActor.id,
        invoiceNumber: invoiceNumber,
        checkoutKey: normalizedKey == null || normalizedKey.isEmpty
            ? null
            : normalizedKey,
        date: isoDate,
        subtotal: subtotal,
        discount: discount,
        tax: tax,
        total: total,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        paymentMethod: paymentMethod,
        status: AppConstants.statusCompleted,
        note: note?.trim().isEmpty ?? true ? null : note!.trim(),
        timestamp: isoTs,
      );

      for (final line in preparedLines) {
        await _transactionRepository.insertDetail(
          txn,
          transactionId: txId,
          productId: line.product.id,
          productName: line.product.name,
          quantity: line.quantity,
          unitPrice: line.product.sellingPrice,
          purchasePrice: line.product.purchasePrice,
          discount: line.discount,
          subtotal: line.subtotal,
          timestamp: isoTs,
        );

        await _stockService.decrementStock(
          txn,
          productId: line.product.id,
          quantity: line.quantity,
          userId: freshActor.id,
          referenceType: 'transaction',
          referenceId: txId,
          note: 'Penjualan $invoiceNumber',
          timestamp: isoTs,
        );
      }

      if (paymentMethod == AppConstants.paymentCash) {
        await _cashService.recordIn(
          txn,
          userId: freshActor.id,
          amount: total,
          description: 'Penjualan Tunai $invoiceNumber',
          referenceType: 'sale',
          referenceId: txId,
          date: isoDate,
          timestamp: isoTs,
        );
      }

      final tx = (await _transactionRepository.findById(txn, txId))!;
      final details = await _transactionRepository.getDetails(txn, txId);
      return TransactionWithDetails(transaction: tx, details: details);
    });
  }

  /// Voids a completed transaction atomically (`STOCK-BR-002`, `CASH-BR-003`, `CASH-BR-004`, `MOB-BR-007`).
  Future<TransactionWithDetails> voidTransaction(
    UserModel actor,
    int transactionId, {
    DateTime? timestamp,
  }) async {
    AuthorizationService.requireCanVoidTransaction(actor);
    final effectiveTime = timestamp ?? DateTime.now();
    final isoDate = DateFormatter.toIsoDate(effectiveTime);
    final isoTs = DateFormatter.toIsoTimestamp(effectiveTime);

    final db = await _database.database;
    return db.transaction((txn) async {
      final freshActor = await _userRepository.findByIdWithRole(txn, actor.id);
      if (freshActor == null || !freshActor.isActive) {
        throw const AuthenticationException('Akun Anda telah dinonaktifkan.');
      }
      AuthorizationService.requireCanVoidTransaction(freshActor);

      final tx = await _transactionRepository.findById(txn, transactionId);
      if (tx == null) {
        throw const NotFoundException('Transaksi tidak ditemukan.');
      }
      if (tx.status != AppConstants.statusCompleted) {
        throw const ValidationException(
          'Transaksi yang sudah dibatalkan tidak dapat di-void ulang.',
        );
      }

      await _transactionRepository.updateStatus(
        txn,
        transactionId: transactionId,
        status: AppConstants.statusVoided,
        timestamp: isoTs,
      );

      final details = await _transactionRepository.getDetails(
        txn,
        transactionId,
      );
      for (final detail in details) {
        await _stockService.incrementStock(
          txn,
          productId: detail.productId,
          quantity: detail.quantity,
          userId: freshActor.id,
          type: AppConstants.stockReturn,
          referenceType: 'void_transaction',
          referenceId: transactionId,
          note: 'Retur void ${tx.invoiceNumber}',
          timestamp: isoTs,
        );
      }

      if (tx.paymentMethod == AppConstants.paymentCash) {
        await _cashService.recordOut(
          txn,
          userId: freshActor.id,
          amount: tx.total,
          description: 'Pembatalan Penjualan Tunai ${tx.invoiceNumber}',
          referenceType: 'void_sale',
          referenceId: transactionId,
          date: isoDate,
          timestamp: isoTs,
        );
      }

      final updated = (await _transactionRepository.findById(
        txn,
        transactionId,
      ))!;
      return TransactionWithDetails(transaction: updated, details: details);
    });
  }

  /// Lists transaction history scoped by role (`DEC-015`: Cashier sees own only).
  Future<List<TransactionModel>> getHistory(
    UserModel actor, {
    String? date,
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    AuthorizationService.requireCanAccessPos(actor);
    final db = await _database.database;
    final scopedUserId = AuthorizationService.canViewAllTransactions(actor)
        ? null
        : actor.id;
    return _transactionRepository.getHistory(
      db,
      userId: scopedUserId,
      date: date,
      status: status,
      limit: limit,
      offset: offset,
    );
  }

  Future<TransactionWithDetails> getTransactionDetail(
    UserModel actor,
    int transactionId,
  ) async {
    AuthorizationService.requireActiveUser(actor);
    final db = await _database.database;
    final tx = await _transactionRepository.findById(db, transactionId);
    if (tx == null) {
      throw const NotFoundException('Transaksi tidak ditemukan.');
    }
    AuthorizationService.requireCanViewTransaction(actor, tx);
    final details = await _transactionRepository.getDetails(db, transactionId);
    return TransactionWithDetails(transaction: tx, details: details);
  }
}
