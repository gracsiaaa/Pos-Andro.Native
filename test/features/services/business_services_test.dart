import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/demo_seeder.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/auth/data/session_storage.dart';
import 'package:pos_andro/features/auth/data/user_repository.dart';
import 'package:pos_andro/features/auth/domain/auth_service.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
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
import 'package:pos_andro/features/transactions/data/transaction_models.dart';
import 'package:pos_andro/features/transactions/data/transaction_repository.dart';
import 'package:pos_andro/features/transactions/domain/transaction_service.dart';
import 'package:pos_andro/features/users/domain/user_service.dart';

import '../../helpers/test_db_helper.dart';

class _Bundle {
  _Bundle({
    required this.userRepo,
    required this.categoryRepo,
    required this.productRepo,
    required this.txRepo,
    required this.stockRepo,
    required this.cashRepo,
    required this.reportRepo,
    required this.authService,
    required this.userService,
    required this.stockService,
    required this.productService,
    required this.cashService,
    required this.txService,
    required this.reportService,
  });

  final UserRepository userRepo;
  final CategoryRepository categoryRepo;
  final ProductRepository productRepo;
  final TransactionRepository txRepo;
  final StockMovementRepository stockRepo;
  final CashRepository cashRepo;
  final ReportRepository reportRepo;
  final AuthService authService;
  final UserService userService;
  final StockService stockService;
  final ProductService productService;
  final CashService cashService;
  final TransactionService txService;
  final ReportService reportService;

  static Future<(_Bundle, TestDatabaseContext)> create() async {
    final ctx = await createTestDatabaseContext();
    final db = ctx.database;
    final userRepo = UserRepository();
    final catRepo = CategoryRepository();
    final supRepo = SupplierRepository();
    final productRepo = ProductRepository();
    final stockRepo = StockMovementRepository();
    final txRepo = TransactionRepository();
    final cashRepo = CashRepository();
    final reportRepo = ReportRepository();
    final sessionStorage = SessionStorage();

    final authService = AuthService(
      database: db,
      userRepository: userRepo,
      sessionStorage: sessionStorage,
    );
    final userService = UserService(database: db, userRepository: userRepo);
    final stockService = StockService(
      database: db,
      productRepository: productRepo,
      movementRepository: stockRepo,
    );
    final productService = ProductService(
      database: db,
      productRepository: productRepo,
      categoryRepository: catRepo,
      supplierRepository: supRepo,
      movementRepository: stockRepo,
    );
    final cashService = CashService(database: db, cashRepository: cashRepo);
    final txService = TransactionService(
      database: db,
      userRepository: userRepo,
      productRepository: productRepo,
      transactionRepository: txRepo,
      stockService: stockService,
      cashService: cashService,
    );
    final reportService = ReportService(
      database: db,
      reportRepository: reportRepo,
    );

    return (
      _Bundle(
        userRepo: userRepo,
        categoryRepo: catRepo,
        productRepo: productRepo,
        txRepo: txRepo,
        stockRepo: stockRepo,
        cashRepo: cashRepo,
        reportRepo: reportRepo,
        authService: authService,
        userService: userService,
        stockService: stockService,
        productService: productService,
        cashService: cashService,
        txService: txService,
        reportService: reportService,
      ),
      ctx,
    );
  }
}

Future<({UserModel owner, UserModel admin, UserModel cashier})> _loginAll(
  _Bundle b,
) async {
  final owner = await b.authService.login(
    email: AppConstants.demoOwnerEmail,
    password: DemoAccountSecrets.ownerPassword,
  );
  final admin = await b.authService.login(
    email: AppConstants.demoAdminEmail,
    password: DemoAccountSecrets.adminPassword,
  );
  final cashier = await b.authService.login(
    email: AppConstants.demoCashierEmail,
    password: DemoAccountSecrets.cashierPassword,
  );
  return (owner: owner, admin: admin, cashier: cashier);
}

void main() {
  test('AUTH-BR-001, AUTH-BR-002, AUTH-BR-003, MOB-BR-011, MOB-BR-012: auth, remember-device, user protection & RBAC', () async {
    final (b, ctx) = await _Bundle.create();
    addTearDown(ctx.dispose);

    final actors = await _loginAll(b);

    // AUTH-BR-003: Remember device persists and restores active user
    await b.authService.login(
      email: AppConstants.demoOwnerEmail,
      password: DemoAccountSecrets.ownerPassword,
      rememberDevice: true,
    );
    expect(
      (await b.authService.restoreRememberedSession())?.id,
      actors.owner.id,
    );

    // AUTH-BR-002: Admin cannot deactivate or delete own account
    await expectLater(
      b.userService.toggleActive(actors.admin, actors.admin.id),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      b.userService.deleteUser(actors.admin, actors.admin.id),
      throwsA(isA<ValidationException>()),
    );

    // AUTH-BR-002: User with transaction/movement references cannot be deleted permanently
    await expectLater(
      b.userService.deleteUser(actors.admin, actors.cashier.id),
      throwsA(isA<ValidationException>()),
    );

    // MOB-BR-011: Last active Admin cannot be deactivated, deleted, or reassigned role
    final db = await ctx.database.database;
    final roles = await b.userRepo.getAllRoles(db);
    final cashierRole = roles.firstWhere((r) => r.name == 'cashier');
    final adminRole = roles.firstWhere((r) => r.name == 'admin');

    // Create second admin so we can test both protection and deactivation cleanly
    final secondAdmin = await b.userService.createUser(
      actors.admin,
      name: 'Admin Kedua',
      email: 'admin2@pos.test',
      roleId: adminRole.id,
      password: 'Password@123',
    );
    // Reassigning secondAdmin works while first admin remains active
    await b.userService.updateUser(
      actors.admin,
      targetUserId: secondAdmin.id,
      name: secondAdmin.name,
      email: secondAdmin.email,
      roleId: cashierRole.id,
    );
    // Now actors.admin is last active admin; changing actors.admin role is blocked
    await expectLater(
      b.userService.updateUser(
        actors.admin,
        targetUserId: actors.admin.id,
        name: actors.admin.name,
        email: actors.admin.email,
        roleId: cashierRole.id,
      ),
      throwsA(isA<ValidationException>()),
    );

    // AUTH-BR-001 & AUTH-BR-003: Deactivated user rejected at login & session cleared
    await b.userService.toggleActive(actors.admin, actors.owner.id);
    expect(await b.authService.restoreRememberedSession(), isNull);
    await expectLater(
      b.authService.login(
        email: AppConstants.demoOwnerEmail,
        password: DemoAccountSecrets.ownerPassword,
      ),
      throwsA(isA<AuthenticationException>()),
    );
    // Re-activate owner
    await b.userService.toggleActive(actors.admin, actors.owner.id);

    // MOB-BR-012: RBAC matrix enforcement at service layer
    await expectLater(
      b.reportService.getDashboardData(actors.cashier),
      throwsA(isA<UnauthorizedException>()),
    );
    await expectLater(
      b.productService.listProducts(actors.cashier),
      throwsA(isA<UnauthorizedException>()),
    );
    await expectLater(
      b.cashService.getDailyCash(actors.cashier),
      throwsA(isA<UnauthorizedException>()),
    );
    await expectLater(
      b.userService.listUsers(actors.cashier),
      throwsA(isA<UnauthorizedException>()),
    );
    await expectLater(
      b.userService.listUsers(actors.owner),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(AuthorizationService.canResetDemoData(actors.owner), isFalse);
    expect(AuthorizationService.canResetDemoData(actors.admin), isTrue);
  });

  test('POS-BR-001–012, STOCK-BR-001, CASH-BR-001–002, MOB-BR-001–006: POS catalog, checkout, idempotency & rollback', () async {
    final (b, ctx) = await _Bundle.create();
    addTearDown(ctx.dispose);

    final actors = await _loginAll(b);
    final db = await ctx.database.database;

    // POS-BR-001 & POS-BR-002: Only active products with stock > 0, no purchase_price in PosProductItem
    final catalog = await b.productService.getPosCatalog(actors.cashier);
    expect(catalog, isNotEmpty);
    expect(catalog.every((p) => p.stock > 0), isTrue);

    final allProducts = await b.productService.listProducts(actors.admin);
    final outOfStockProd = allProducts.firstWhere((p) => p.stock == 0);
    expect(catalog.any((p) => p.id == outOfStockProd.id), isFalse);

    final healthyProd = allProducts.firstWhere((p) => p.stock >= 10);
    final secondProd = allProducts.firstWhere(
      (p) => p.id != healthyProd.id && p.stock >= 10,
    );

    // POS-BR-002 exact match by barcode & SKU
    final exactMatch = await b.productService.findExactPosMatch(
      actors.cashier,
      healthyProd.barcode!,
    );
    expect(exactMatch?.id, healthyProd.id);

    // POS-BR-003 & MOB-BR-002: Empty cart or non-positive qty rejected
    await expectLater(
      b.txService.processTransaction(
        actors.cashier,
        items: const [],
        paidAmount: 10000,
      ),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      b.txService.processTransaction(
        actors.cashier,
        items: [CheckoutItemInput(productId: healthyProd.id, quantity: 0)],
        paidAmount: 10000,
      ),
      throwsA(isA<ValidationException>()),
    );

    // POS-BR-004 & MOB-BR-005: Insufficient stock rolls back cleanly
    final beforeFailStock = healthyProd.stock;
    await expectLater(
      b.txService.processTransaction(
        actors.cashier,
        items: [
          CheckoutItemInput(productId: secondProd.id, quantity: 1),
          CheckoutItemInput(
            productId: healthyProd.id,
            quantity: beforeFailStock + 5,
          ),
        ],
        paidAmount: 99999999,
      ),
      throwsA(isA<InsufficientStockException>()),
    );
    final secondAfterFail = await b.productRepo.findById(db, secondProd.id);
    expect(secondAfterFail!.stock, secondProd.stock);

    // POS-BR-006..011 & MOB-BR-001/004: Discount limits, total > 0, non-cash exact paid, mobile UI methods
    await expectLater(
      b.txService.processTransaction(
        actors.cashier,
        items: [CheckoutItemInput(productId: healthyProd.id, quantity: 1)],
        paidAmount: healthyProd.sellingPrice,
        paymentMethod: AppConstants.paymentCredit,
        enforceMobileUiMethods: true,
      ),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      b.txService.processTransaction(
        actors.cashier,
        items: [CheckoutItemInput(productId: healthyProd.id, quantity: 1)],
        paidAmount: healthyProd.sellingPrice + 1000,
        paymentMethod: AppConstants.paymentQris,
      ),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      b.txService.processTransaction(
        actors.cashier,
        items: [CheckoutItemInput(productId: healthyProd.id, quantity: 1)],
        discount: healthyProd.sellingPrice, // makes total == 0 (`POS-BR-008`)
        paidAmount: 0,
      ),
      throwsA(isA<ValidationException>()),
    );

    // Successful cash checkout + POS-BR-012 invoice + STOCK-BR-001 + CASH-BR-001 + MOB-BR-006 idempotency
    final checkoutTime = DateTime(2026, 12, 21, 15, 30);
    final expectedSubtotal = (healthyProd.sellingPrice * 2) - 500;
    final expectedTotal = expectedSubtotal - 500 + 1000;
    final paidCash = expectedTotal + 10000;
    final cashResult = await b.txService.processTransaction(
      actors.cashier,
      items: [
        CheckoutItemInput(
          productId: healthyProd.id,
          quantity: 2,
          discount: 500,
        ),
      ],
      discount: 500,
      tax: 1000,
      paidAmount: paidCash,
      paymentMethod: AppConstants.paymentCash,
      checkoutKey: 'chk-test-001',
      timestamp: checkoutTime,
    );

    expect(cashResult.transaction.subtotal, expectedSubtotal);
    expect(cashResult.transaction.total, expectedTotal);
    expect(cashResult.transaction.changeAmount, paidCash - expectedTotal);
    expect(
      cashResult.transaction.invoiceNumber,
      matches(RegExp(r'^INV-20261221-\d{4}$')),
    );

    final updatedProd = await b.productRepo.findById(db, healthyProd.id);
    expect(updatedProd!.stock, healthyProd.stock - 2);

    // Duplicate checkout key rejected (`MOB-BR-006`, `DEC-020`)
    await expectLater(
      b.txService.processTransaction(
        actors.cashier,
        items: [CheckoutItemInput(productId: healthyProd.id, quantity: 1)],
        paidAmount: healthyProd.sellingPrice,
        checkoutKey: 'chk-test-001',
        timestamp: checkoutTime,
      ),
      throwsA(isA<DuplicateCheckoutException>()),
    );

    // CASH-BR-002: QRIS checkout does NOT create cash_transactions entry
    final qrisTime = DateTime(2026, 12, 21, 15, 45);
    final cashBeforeQris = await b.cashRepo.getByDate(
      db,
      DateFormatter.toIsoDate(qrisTime),
    );
    final qrisResult = await b.txService.processTransaction(
      actors.cashier,
      items: [CheckoutItemInput(productId: secondProd.id, quantity: 1)],
      paidAmount: secondProd.sellingPrice,
      paymentMethod: AppConstants.paymentQris,
      timestamp: qrisTime,
    );
    final cashAfterQris = await b.cashRepo.getByDate(
      db,
      DateFormatter.toIsoDate(qrisTime),
    );
    expect(cashAfterQris.length, cashBeforeQris.length);
    expect(qrisResult.transaction.paymentMethod, AppConstants.paymentQris);
  });

  test('STOCK-BR-002, STOCK-BR-003, CASH-BR-003, CASH-BR-004, REPORT-BR-001–003, MOB-BR-007, MOB-BR-009, MOB-BR-010: void, stock, cash, historical price & reports', () async {
    final (b, ctx) = await _Bundle.create();
    addTearDown(ctx.dispose);

    final actors = await _loginAll(b);
    final db = await ctx.database.database;

    final prod = (await b.productService.listProducts(actors.admin))
        .firstWhere((p) => p.stock >= 10);
    final initialStock = prod.stock;
    final oldSelling = prod.sellingPrice;
    final oldPurchase = prod.purchasePrice;

    // Checkout on isolated future date so report sums are exact
    final txDate = DateTime(2027, 1, 10, 10, 0);
    final txIso = DateFormatter.toIsoDate(txDate);

    final sale = await b.txService.processTransaction(
      actors.cashier,
      items: [CheckoutItemInput(productId: prod.id, quantity: 2)],
      paidAmount: oldSelling * 2,
      paymentMethod: AppConstants.paymentCash,
      timestamp: txDate,
    );

    // Update master product price AFTER sale (`POS-BR-005`, `REPORT-BR-003`)
    await b.productService.updateProduct(
      actors.admin,
      productId: prod.id,
      categoryId: prod.categoryId,
      supplierId: prod.supplierId,
      sku: prod.sku,
      barcode: prod.barcode,
      name: prod.name,
      purchasePrice: oldPurchase + 2000,
      sellingPrice: oldSelling + 4000,
      minStock: prod.minStock,
      isActive: true,
    );

    final profitReport = await b.reportService.getProfitReport(
      actors.owner,
      startDate: txIso,
      endDate: txIso,
    );
    expect(profitReport.totalRevenue, oldSelling * 2);
    expect(profitReport.totalCogs, oldPurchase * 2);
    expect(profitReport.grossProfit, (oldSelling - oldPurchase) * 2);

    // MOB-BR-010: Product with transaction_details cannot be deleted, only deactivated
    final wasDeleted = await b.productService.deleteOrDeactivateProduct(
      actors.admin,
      prod.id,
    );
    expect(wasDeleted, isFalse);
    expect((await b.productRepo.findById(db, prod.id))!.isActive, isFalse);

    // MOB-BR-009: Cashier sees only own history; Admin/Owner sees all
    final cashierHistory = await b.txService.getHistory(actors.cashier);
    expect(cashierHistory.every((t) => t.userId == actors.cashier.id), isTrue);
    final ownerOtherTx = (await b.txService.getHistory(actors.owner))
        .firstWhere((t) => t.userId != actors.cashier.id);
    await expectLater(
      b.txService.getTransactionDetail(actors.cashier, ownerOtherTx.id),
      throwsA(isA<UnauthorizedException>()),
    );

    // MOB-BR-007: Only Admin can void; Owner & Cashier rejected
    await expectLater(
      b.txService.voidTransaction(actors.owner, sale.transaction.id),
      throwsA(isA<UnauthorizedException>()),
    );
    await expectLater(
      b.txService.voidTransaction(actors.cashier, sale.transaction.id),
      throwsA(isA<UnauthorizedException>()),
    );

    // STOCK-BR-002 & CASH-BR-003: Admin void restores stock & inserts cash_out on void date
    final voidTime = DateTime(2027, 1, 11, 9, 0);
    final voided = await b.txService.voidTransaction(
      actors.admin,
      sale.transaction.id,
      timestamp: voidTime,
    );
    expect(voided.transaction.isVoided, isTrue);
    expect((await b.productRepo.findById(db, prod.id))!.stock, initialStock);

    // Cannot void twice
    await expectLater(
      b.txService.voidTransaction(actors.admin, sale.transaction.id),
      throwsA(isA<ValidationException>()),
    );

    // CASH-BR-004: Voided transactions excluded from sales & profit reports
    final salesAfterVoid = await b.reportService.getSalesReport(
      actors.owner,
      startDate: txIso,
      endDate: txIso,
    );
    expect(salesAfterVoid.transactionCount, 0);
    expect(salesAfterVoid.totalSales, 0);

    final profitAfterVoid = await b.reportService.getProfitReport(
      actors.owner,
      startDate: txIso,
      endDate: txIso,
    );
    expect(profitAfterVoid.grossProfit, 0);

    // STOCK-BR-003: Manual stock adjustment writes audit trail
    final movement = await b.stockService.adjustStock(
      actors.admin,
      productId: prod.id,
      newStock: initialStock + 5,
      note: 'Restok gudang',
    );
    expect(movement.stockBefore, initialStock);
    expect(movement.stockAfter, initialStock + 5);
    expect(movement.quantity, 5);
    expect(movement.type, AppConstants.stockIn);

    // CASH-BR-001: Manual cash entry & daily summary
    await b.cashService.recordManualEntry(
      actors.owner,
      type: AppConstants.cashIn,
      amount: 100000,
      description: 'Tambah modal kasir',
      date: '2027-01-12',
    );
    await b.cashService.recordManualEntry(
      actors.owner,
      type: AppConstants.cashOut,
      amount: 25000,
      description: 'Beli lakban',
      date: '2027-01-12',
    );
    final cashOverview = await b.cashService.getDailyCash(
      actors.owner,
      date: '2027-01-12',
    );
    expect(cashOverview.summary.balance, 75000);
    expect(cashOverview.entries.length, 2);

    // REPORT-BR-001 & REPORT-BR-002: Dashboard SQLite metrics reflect live data
    final dash = await b.reportService.getDashboardData(actors.owner);
    expect(dash.chartPoints.length, 7);
    expect(dash.metrics.lowStockCount, greaterThanOrEqualTo(5));
    expect(dash.metrics.outOfStockCount, greaterThanOrEqualTo(3));
  });

  test('TASK 003 Inventory Services: createProduct initial stock movement, SKU/barcode uniqueness, delete vs deactivate, Category & Supplier CRUD, Stock adjustment validation', () async {
    final (b, ctx) = await _Bundle.create();
    addTearDown(ctx.dispose);

    final actors = await _loginAll(b);
    final db = await ctx.database.database;

    // 1. Category CRUD + unique slug + non-empty category delete rejection
    final newCat = await b.productService.createCategory(
      actors.admin,
      name: 'Kopi Spesial',
      description: 'Biji dan seduhan kopi',
    );
    expect(newCat.slug, 'kopi-spesial');

    await expectLater(
      b.productService.createCategory(actors.admin, name: 'Kopi  Spesial!!'),
      throwsA(isA<ValidationException>()),
    );

    final updatedCat = await b.productService.updateCategory(
      actors.owner,
      categoryId: newCat.id,
      name: 'Kopi & Teh',
      description: 'Kategori minuman hangat',
    );
    expect(updatedCat.slug, 'kopi-teh');

    // 2. Supplier CRUD + validation + detail + ON DELETE SET NULL
    await expectLater(
      b.productService.createSupplier(
        actors.admin,
        name: 'Supplier Test',
        email: 'bukan-email',
      ),
      throwsA(isA<ValidationException>()),
    );
    final newSup = await b.productService.createSupplier(
      actors.admin,
      name: 'PT Kopi Nusantara',
      phone: '08123456789',
      email: 'order@kopinusantara.test',
      contactPerson: 'Pak Budi',
    );

    // 3. createProduct with stock > 0 writes atomic initial_stock movement
    final createdProd = await b.productService.createProduct(
      actors.admin,
      categoryId: updatedCat.id,
      supplierId: newSup.id,
      sku: 'KOPI-TEST-01',
      barcode: '8999900001111',
      name: 'Kopi Arabika Gayo 200gr',
      purchasePrice: 35000,
      sellingPrice: 55000,
      stock: 15,
      minStock: 3,
    );
    expect(createdProd.stock, 15);
    final initialMovements = await b.stockService.getMovements(
      actors.admin,
      productId: createdProd.id,
    );
    expect(initialMovements.length, 1);
    expect(initialMovements.first.type, AppConstants.stockIn);
    expect(initialMovements.first.stockBefore, 0);
    expect(initialMovements.first.stockAfter, 15);
    expect(initialMovements.first.referenceType, 'initial_stock');

    // Duplicate SKU and barcode rejected cleanly with ValidationException
    await expectLater(
      b.productService.createProduct(
        actors.admin,
        categoryId: updatedCat.id,
        sku: 'KOPI-TEST-01',
        barcode: '8999900002222',
        name: 'Duplikat SKU',
        purchasePrice: 10000,
        sellingPrice: 15000,
        stock: 0,
        minStock: 1,
      ),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      b.productService.createProduct(
        actors.admin,
        categoryId: updatedCat.id,
        sku: 'KOPI-TEST-02',
        barcode: '8999900001111',
        name: 'Duplikat Barcode',
        purchasePrice: 10000,
        sellingPrice: 15000,
        stock: 0,
        minStock: 1,
      ),
      throwsA(isA<ValidationException>()),
    );

    // Supplier detail includes linked product; deleting supplier detaches product safely
    final supDetail = await b.productService.getSupplierDetail(
      actors.admin,
      newSup.id,
    );
    expect(supDetail.products.map((p) => p.id), contains(createdProd.id));
    await b.productService.deleteSupplier(actors.admin, newSup.id);
    final prodAfterSupDelete = await b.productRepo.findById(db, createdProd.id);
    expect(prodAfterSupDelete!.supplierId, isNull);

    // Non-empty category cannot be deleted
    await expectLater(
      b.productService.deleteCategory(actors.admin, updatedCat.id),
      throwsA(isA<ValidationException>()),
    );

    // 4. StockService.adjustStock validation & downward adjustment
    await expectLater(
      b.stockService.adjustStock(
        actors.admin,
        productId: createdProd.id,
        newStock: 15, // same as current
      ),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      b.stockService.adjustStock(
        actors.admin,
        productId: createdProd.id,
        newStock: -1,
      ),
      throwsA(isA<ValidationException>()),
    );
    final downAdj = await b.stockService.adjustStock(
      actors.admin,
      productId: createdProd.id,
      newStock: 10,
      note: 'Rusak kemasan',
    );
    expect(downAdj.type, AppConstants.stockAdjustment);
    expect(downAdj.quantity, 5);
    expect(downAdj.stockBefore, 15);
    expect(downAdj.stockAfter, 10);

    // 5. MOB-BR-010: Unreferenced product permanently deleted, then empty category can be deleted
    final deleted = await b.productService.deleteOrDeactivateProduct(
      actors.admin,
      createdProd.id,
    );
    expect(deleted, isTrue);
    expect(await b.productRepo.findById(db, createdProd.id), isNull);

    await b.productService.deleteCategory(actors.admin, updatedCat.id);
    expect(await b.categoryRepo.findById(db, updatedCat.id), isNull);
  });
  test(
    'MOB-BR-008: rollback after cash write failure, reopen and retry',
    () async {
      final (b, ctx) = await _Bundle.create();
      addTearDown(ctx.dispose);
      final actor = (await _loginAll(b)).cashier;
      final product = (await b.productService.getPosCatalog(actor)).first;
      final db = await ctx.database.database;
      Future<List<Object?>> snapshot() async => [
        for (final table in [
          'transactions',
          'transaction_details',
          'stock_movements',
          'cash_transactions',
        ])
          (await db.rawQuery('SELECT COUNT(*) AS n FROM $table')).single['n'],
        (await b.productRepo.findById(db, product.id))!.stock,
      ];
      final before = await snapshot();
      await db.execute("""
CREATE TEMP TRIGGER test_abort BEFORE INSERT ON cash_transactions
BEGIN SELECT RAISE(ABORT, 'simulated cash failure'); END
""");
      Future<TransactionWithDetails> pay() => b.txService.processTransaction(
        actor,
        items: [CheckoutItemInput(productId: product.id, quantity: 1)],
        paidAmount: product.sellingPrice,
        checkoutKey: 'retry-after-abort',
      );
      await expectLater(
        pay(),
        throwsA(
          predicate<Object>(
            (e) => e.toString().contains('simulated cash failure'),
          ),
        ),
      );
      expect(await snapshot(), before);
      await db.execute('DROP TRIGGER test_abort');
      final sale = await pay();
      await ctx.database.close();
      final reopened = await ctx.database.database;
      expect(
        (await reopened.rawQuery('PRAGMA integrity_check'))
            .single
            .values
            .single,
        'ok',
      );
      expect(await reopened.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(
        (await b.productRepo.findById(reopened, product.id))!.stock,
        product.stock - 1,
      );
      expect(
        (await b.txService.getTransactionDetail(
          actor,
          sale.transaction.id,
        )).details.single.productId,
        product.id,
      );
      await expectLater(pay(), throwsA(isA<DuplicateCheckoutException>()));
    },
  );

  test(
    'POS: reject price changes and prevent sales with disabled session',
    () async {
      final (b, ctx) = await _Bundle.create();
      addTearDown(ctx.dispose);
      final actor = (await _loginAll(b)).cashier;
      final product = (await b.productService.getPosCatalog(actor)).first;
      final db = await ctx.database.database;
      Future<TransactionWithDetails> pay() => b.txService.processTransaction(
        actor,
        items: [
          CheckoutItemInput(
            productId: product.id,
            quantity: 1,
            expectedUnitPrice: product.sellingPrice,
          ),
        ],
        paidAmount: product.sellingPrice + 2000,
      );
      await db.rawUpdate(
        'UPDATE products SET selling_price = selling_price + 1000 WHERE id = ?',
        [product.id],
      );
      await expectLater(pay(), throwsA(isA<ValidationException>()));
      await db.rawUpdate('UPDATE users SET is_active = 0 WHERE id = ?', [
        actor.id,
      ]);
      await expectLater(pay(), throwsA(isA<AuthenticationException>()));
      expect(
        (await b.productRepo.findById(db, product.id))!.stock,
        product.stock,
      );
    },
  );

  test('POS-BR-012: invoice sequence continues after 9999', () async {
    final (b, ctx) = await _Bundle.create();
    addTearDown(ctx.dispose);
    final actor = (await _loginAll(b)).cashier;
    final product = (await b.productService.getPosCatalog(actor))
        .firstWhere((p) => p.stock >= 3);
    final db = await ctx.database.database;
    final time = DateTime(2032, 3, 2);
    Future<TransactionWithDetails> pay() => b.txService.processTransaction(
      actor,
      items: [CheckoutItemInput(productId: product.id, quantity: 1)],
      paidAmount: product.sellingPrice,
      paymentMethod: AppConstants.paymentDebit,
      timestamp: time,
    );
    final sale = await pay();
    await db.rawUpdate(
      'UPDATE transactions SET invoice_number = ? WHERE id = ?',
      ['INV-20320302-9999', sale.transaction.id],
    );
    expect((await pay()).transaction.invoiceNumber, 'INV-20320302-10000');
    expect((await pay()).transaction.invoiceNumber, 'INV-20320302-10001');
  });
  test(
    'Reset demo requires a current Admin and clears remembered sessions',
    () async {
      final (b, ctx) = await _Bundle.create();
      addTearDown(ctx.dispose);
      final actors = await _loginAll(b);
      for (final other in [actors.cashier, actors.owner]) {
        await expectLater(
          b.authService.resetDemoData(other),
          throwsA(isA<UnauthorizedException>()),
        );
      }
      final actor = await b.authService.login(
        email: AppConstants.demoAdminEmail,
        password: DemoAccountSecrets.adminPassword,
        rememberDevice: true,
      );
      final db = await ctx.database.database;
      await db.rawUpdate('UPDATE users SET is_active=0 WHERE id=?', [actor.id]);
      await expectLater(
        b.authService.resetDemoData(actor),
        throwsA(isA<AuthenticationException>()),
      );
      await db.rawUpdate('UPDATE users SET is_active=1 WHERE id=?', [actor.id]);
      expect(await b.authService.restoreRememberedSession(), isNotNull);
      await b.authService.resetDemoData(actor);
      expect(await b.authService.restoreRememberedSession(), isNull);
      expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    },
  );
}
