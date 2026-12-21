import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/app_database.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:pos_andro/features/categories/data/category_model.dart';
import 'package:pos_andro/features/categories/data/category_repository.dart';
import 'package:pos_andro/features/products/data/product_model.dart';
import 'package:pos_andro/features/products/data/product_repository.dart';
import 'package:pos_andro/features/stock/data/stock_movement_repository.dart';
import 'package:pos_andro/features/suppliers/data/supplier_model.dart';
import 'package:pos_andro/features/suppliers/data/supplier_repository.dart';
import 'package:sqflite/sqflite.dart';

class SupplierDetailData {
  const SupplierDetailData({required this.supplier, required this.products});

  final SupplierModel supplier;
  final List<ProductModel> products;
}

class ProductService {
  ProductService({
    required this._database,
    required this._productRepository,
    required this._categoryRepository,
    required this._supplierRepository,
    StockMovementRepository? movementRepository,
  }) : _movementRepository = movementRepository ?? StockMovementRepository();

  final AppDatabase _database;
  final ProductRepository _productRepository;
  final CategoryRepository _categoryRepository;
  final SupplierRepository _supplierRepository;
  final StockMovementRepository _movementRepository;

  Future<List<PosProductItem>> getPosCatalog(
    UserModel actor, {
    String? search,
    int? categoryId,
  }) async {
    AuthorizationService.requireCanAccessPos(actor);
    final db = await _database.database;
    return _productRepository.getPosCatalog(
      db,
      search: search,
      categoryId: categoryId,
    );
  }

  Future<PosProductItem?> findExactPosMatch(
    UserModel actor,
    String code,
  ) async {
    AuthorizationService.requireCanAccessPos(actor);
    final db = await _database.database;
    return _productRepository.findExactPosMatch(db, code);
  }

  Future<List<ProductModel>> listProducts(
    UserModel actor, {
    String? search,
    int? categoryId,
    int? supplierId,
    bool? isActive,
  }) async {
    AuthorizationService.requireCanManageProducts(actor);
    final db = await _database.database;
    return _productRepository.getAll(
      db,
      search: search,
      categoryId: categoryId,
      supplierId: supplierId,
      isActive: isActive,
    );
  }

  Future<ProductModel> createProduct(
    UserModel actor, {
    required int categoryId,
    int? supplierId,
    required String sku,
    String? barcode,
    required String name,
    String? description,
    required int purchasePrice,
    required int sellingPrice,
    required int stock,
    required int minStock,
    bool isActive = true,
  }) async {
    AuthorizationService.requireCanManageProducts(actor);
    final cleanSku = BusinessValidators.requireNonEmpty(sku, 'SKU');
    final cleanName = BusinessValidators.requireNonEmpty(name, 'Nama produk');
    final cleanBarcode = _normalizeOptional(barcode);
    final cleanDesc = _normalizeOptional(description);
    BusinessValidators.requireNonNegativeMoney(purchasePrice, 'Harga beli');
    BusinessValidators.requireNonNegativeMoney(sellingPrice, 'Harga jual');
    BusinessValidators.requireNonNegativeMoney(stock, 'Stok awal');
    BusinessValidators.requireNonNegativeMoney(minStock, 'Stok minimum');

    final db = await _database.database;
    return db.transaction((txn) async {
      await _requireValidCategoryAndSupplier(
        txn,
        categoryId: categoryId,
        supplierId: supplierId,
      );
      await _requireUniqueSkuAndBarcode(
        txn,
        sku: cleanSku,
        barcode: cleanBarcode,
      );

      final id = await _productRepository.create(
        txn,
        categoryId: categoryId,
        supplierId: supplierId,
        sku: cleanSku,
        barcode: cleanBarcode,
        name: cleanName,
        description: cleanDesc,
        purchasePrice: purchasePrice,
        sellingPrice: sellingPrice,
        stock: stock,
        minStock: minStock,
        isActive: isActive,
      );

      if (stock > 0) {
        await _movementRepository.insert(
          txn,
          productId: id,
          userId: actor.id,
          type: AppConstants.stockIn,
          quantity: stock,
          stockBefore: 0,
          stockAfter: stock,
          referenceType: 'initial_stock',
          referenceId: id,
          note: 'Stok awal produk baru',
        );
      }

      return (await _productRepository.findById(txn, id))!;
    });
  }

  Future<ProductModel> updateProduct(
    UserModel actor, {
    required int productId,
    required int categoryId,
    int? supplierId,
    required String sku,
    String? barcode,
    required String name,
    String? description,
    required int purchasePrice,
    required int sellingPrice,
    required int minStock,
    required bool isActive,
  }) async {
    AuthorizationService.requireCanManageProducts(actor);
    final cleanSku = BusinessValidators.requireNonEmpty(sku, 'SKU');
    final cleanName = BusinessValidators.requireNonEmpty(name, 'Nama produk');
    final cleanBarcode = _normalizeOptional(barcode);
    final cleanDesc = _normalizeOptional(description);
    BusinessValidators.requireNonNegativeMoney(purchasePrice, 'Harga beli');
    BusinessValidators.requireNonNegativeMoney(sellingPrice, 'Harga jual');
    BusinessValidators.requireNonNegativeMoney(minStock, 'Stok minimum');

    final db = await _database.database;
    return db.transaction((txn) async {
      final existing = await _productRepository.findById(txn, productId);
      if (existing == null) {
        throw const NotFoundException('Produk tidak ditemukan.');
      }

      await _requireValidCategoryAndSupplier(
        txn,
        categoryId: categoryId,
        supplierId: supplierId,
      );
      await _requireUniqueSkuAndBarcode(
        txn,
        sku: cleanSku,
        barcode: cleanBarcode,
        excludeId: productId,
      );

      await _productRepository.update(
        txn,
        id: productId,
        categoryId: categoryId,
        supplierId: supplierId,
        sku: cleanSku,
        barcode: cleanBarcode,
        name: cleanName,
        description: cleanDesc,
        purchasePrice: purchasePrice,
        sellingPrice: sellingPrice,
        minStock: minStock,
        isActive: isActive,
      );
      return (await _productRepository.findById(txn, productId))!;
    });
  }

  /// Safe deletion (`MOB-BR-010`): deactivates if referenced by transaction history.
  Future<bool> deleteOrDeactivateProduct(UserModel actor, int productId) async {
    AuthorizationService.requireCanManageProducts(actor);
    final db = await _database.database;
    return db.transaction((txn) async {
      final existing = await _productRepository.findById(txn, productId);
      if (existing == null) {
        throw const NotFoundException('Produk tidak ditemukan.');
      }

      final hasHistory = await _productRepository.hasTransactionDetails(
        txn,
        productId,
      );
      if (hasHistory) {
        await _productRepository.setActive(
          txn,
          productId: productId,
          isActive: false,
        );
        return false; // soft-deactivated
      }
      await _productRepository.delete(txn, productId);
      return true; // permanently deleted
    });
  }

  Future<List<CategoryModel>> listCategories(UserModel actor) async {
    AuthorizationService.requireActiveUser(actor);
    final db = await _database.database;
    return _categoryRepository.getAll(db);
  }

  Future<CategoryModel> createCategory(
    UserModel actor, {
    required String name,
    String? description,
  }) async {
    AuthorizationService.requireCanManageProducts(actor);
    final cleanName = BusinessValidators.requireNonEmpty(name, 'Nama kategori');
    final cleanDesc = _normalizeOptional(description);
    final slug = _generateSlug(cleanName);

    final db = await _database.database;
    return db.transaction((txn) async {
      if (await _categoryRepository.existsSlug(txn, slug)) {
        throw ValidationException(
          'Kategori "$cleanName" atau slug "$slug" sudah digunakan.',
        );
      }
      final id = await _categoryRepository.create(
        txn,
        name: cleanName,
        slug: slug,
        description: cleanDesc,
      );
      return (await _categoryRepository.findById(txn, id))!;
    });
  }

  Future<CategoryModel> updateCategory(
    UserModel actor, {
    required int categoryId,
    required String name,
    String? description,
  }) async {
    AuthorizationService.requireCanManageProducts(actor);
    final cleanName = BusinessValidators.requireNonEmpty(name, 'Nama kategori');
    final cleanDesc = _normalizeOptional(description);
    final slug = _generateSlug(cleanName);

    final db = await _database.database;
    return db.transaction((txn) async {
      final existing = await _categoryRepository.findById(txn, categoryId);
      if (existing == null) {
        throw const NotFoundException('Kategori tidak ditemukan.');
      }
      if (await _categoryRepository.existsSlug(
        txn,
        slug,
        excludeId: categoryId,
      )) {
        throw ValidationException(
          'Kategori "$cleanName" atau slug "$slug" sudah digunakan.',
        );
      }
      await _categoryRepository.update(
        txn,
        id: categoryId,
        name: cleanName,
        slug: slug,
        description: cleanDesc,
      );
      return (await _categoryRepository.findById(txn, categoryId))!;
    });
  }

  Future<void> deleteCategory(UserModel actor, int categoryId) async {
    AuthorizationService.requireCanManageProducts(actor);
    final db = await _database.database;
    final existing = await _categoryRepository.findById(db, categoryId);
    if (existing == null) {
      throw const NotFoundException('Kategori tidak ditemukan.');
    }
    final count = await _categoryRepository.countProducts(db, categoryId);
    if (count > 0) {
      throw const ValidationException(
        'Kategori masih digunakan oleh produk dan tidak dapat dihapus.',
      );
    }
    await _categoryRepository.delete(db, categoryId);
  }

  Future<List<SupplierModel>> listSuppliers(UserModel actor) async {
    AuthorizationService.requireCanManageProducts(actor);
    final db = await _database.database;
    return _supplierRepository.getAll(db);
  }

  Future<SupplierDetailData> getSupplierDetail(
    UserModel actor,
    int supplierId,
  ) async {
    AuthorizationService.requireCanManageProducts(actor);
    final db = await _database.database;
    final supplier = await _supplierRepository.findById(db, supplierId);
    if (supplier == null) {
      throw const NotFoundException('Supplier tidak ditemukan.');
    }
    final products = await _productRepository.getAll(
      db,
      supplierId: supplierId,
    );
    return SupplierDetailData(supplier: supplier, products: products);
  }

  Future<SupplierModel> createSupplier(
    UserModel actor, {
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
  }) async {
    AuthorizationService.requireCanManageProducts(actor);
    final validated = _validateSupplierInput(
      name: name,
      phone: phone,
      email: email,
      address: address,
      contactPerson: contactPerson,
    );

    final db = await _database.database;
    final id = await _supplierRepository.create(
      db,
      name: validated.name,
      phone: validated.phone,
      email: validated.email,
      address: validated.address,
      contactPerson: validated.contactPerson,
    );
    return (await _supplierRepository.findById(db, id))!;
  }

  Future<SupplierModel> updateSupplier(
    UserModel actor, {
    required int supplierId,
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
  }) async {
    AuthorizationService.requireCanManageProducts(actor);
    final validated = _validateSupplierInput(
      name: name,
      phone: phone,
      email: email,
      address: address,
      contactPerson: contactPerson,
    );

    final db = await _database.database;
    final existing = await _supplierRepository.findById(db, supplierId);
    if (existing == null) {
      throw const NotFoundException('Supplier tidak ditemukan.');
    }

    await _supplierRepository.update(
      db,
      id: supplierId,
      name: validated.name,
      phone: validated.phone,
      email: validated.email,
      address: validated.address,
      contactPerson: validated.contactPerson,
    );
    return (await _supplierRepository.findById(db, supplierId))!;
  }

  Future<void> deleteSupplier(UserModel actor, int supplierId) async {
    AuthorizationService.requireCanManageProducts(actor);
    final db = await _database.database;
    final existing = await _supplierRepository.findById(db, supplierId);
    if (existing == null) {
      throw const NotFoundException('Supplier tidak ditemukan.');
    }
    await _supplierRepository.delete(db, supplierId);
  }

  Future<void> _requireValidCategoryAndSupplier(
    DatabaseExecutor executor, {
    required int categoryId,
    int? supplierId,
  }) async {
    final category = await _categoryRepository.findById(executor, categoryId);
    if (category == null) {
      throw const ValidationException('Kategori yang dipilih tidak valid.');
    }
    if (supplierId != null) {
      final supplier = await _supplierRepository.findById(executor, supplierId);
      if (supplier == null) {
        throw const ValidationException('Supplier yang dipilih tidak valid.');
      }
    }
  }

  Future<void> _requireUniqueSkuAndBarcode(
    DatabaseExecutor executor, {
    required String sku,
    String? barcode,
    int? excludeId,
  }) async {
    if (await _productRepository.existsSku(
      executor,
      sku,
      excludeId: excludeId,
    )) {
      throw ValidationException('SKU "$sku" sudah digunakan oleh produk lain.');
    }
    if (barcode != null &&
        await _productRepository.existsBarcode(
          executor,
          barcode,
          excludeId: excludeId,
        )) {
      throw ValidationException(
        'Barcode "$barcode" sudah digunakan oleh produk lain.',
      );
    }
  }

  ({
    String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
  })
  _validateSupplierInput({
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
  }) {
    final cleanName = BusinessValidators.requireNonEmpty(name, 'Nama supplier');
    final cleanPhone = _normalizeOptional(phone);
    final cleanEmail = _normalizeOptional(email);
    final cleanAddress = _normalizeOptional(address);
    final cleanContact = _normalizeOptional(contactPerson);

    if (cleanEmail != null) {
      final emailError = BusinessValidators.validateEmail(cleanEmail);
      if (emailError != null) {
        throw ValidationException(emailError);
      }
    }
    if (cleanPhone != null) {
      final digitsOnly = cleanPhone.replaceAll(RegExp(r'[^0-9]'), '');
      if (digitsOnly.length < 6 ||
          !RegExp(r'^[0-9+\-\s()]+$').hasMatch(cleanPhone)) {
        throw const ValidationException(
          'Nomor telepon supplier tidak valid (minimal 6 digit).',
        );
      }
    }

    return (
      name: cleanName,
      phone: cleanPhone,
      email: cleanEmail,
      address: cleanAddress,
      contactPerson: cleanContact,
    );
  }

  static String? _normalizeOptional(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static String _generateSlug(String input) {
    final lower = input.trim().toLowerCase();
    final replaced = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final collapsed = replaced.replaceAll(RegExp(r'-+'), '-');
    final trimmed = collapsed.replaceAll(RegExp(r'^-+|-+$'), '');
    return trimmed.isEmpty ? 'kategori' : trimmed;
  }
}
