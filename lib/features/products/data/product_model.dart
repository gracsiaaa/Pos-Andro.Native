/// Full product entity (Admin/Owner management; includes `purchasePrice`).
class ProductModel {
  const ProductModel({
    required this.id,
    required this.categoryId,
    this.supplierId,
    this.categoryName,
    this.supplierName,
    required this.sku,
    this.barcode,
    required this.name,
    this.description,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.stock,
    required this.minStock,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int categoryId;
  final int? supplierId;
  final String? categoryName;
  final String? supplierName;
  final String sku;
  final String? barcode;
  final String name;
  final String? description;
  final int purchasePrice;
  final int sellingPrice;
  final int stock;
  final int minStock;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  bool get isOutOfStock => stock <= 0;
  bool get isLowStock => stock > 0 && stock <= minStock;

  factory ProductModel.fromMap(Map<String, Object?> map) {
    return ProductModel(
      id: map['id']! as int,
      categoryId: map['category_id']! as int,
      supplierId: map['supplier_id'] as int?,
      categoryName: map['category_name'] as String?,
      supplierName: map['supplier_name'] as String?,
      sku: map['sku']! as String,
      barcode: map['barcode'] as String?,
      name: map['name']! as String,
      description: map['description'] as String?,
      purchasePrice: map['purchase_price']! as int,
      sellingPrice: map['selling_price']! as int,
      stock: map['stock']! as int,
      minStock: map['min_stock']! as int,
      isActive: (map['is_active']! as int) == 1,
      createdAt: map['created_at']! as String,
      updatedAt: map['updated_at']! as String,
    );
  }
}

/// Safe POS catalog projection that omits `purchasePrice` (`DEC-015`, `POS-001`).
class PosProductItem {
  const PosProductItem({
    required this.id,
    required this.categoryId,
    this.categoryName,
    required this.sku,
    this.barcode,
    required this.name,
    required this.sellingPrice,
    required this.stock,
    required this.minStock,
  });

  final int id;
  final int categoryId;
  final String? categoryName;
  final String sku;
  final String? barcode;
  final String name;
  final int sellingPrice;
  final int stock;
  final int minStock;

  factory PosProductItem.fromMap(Map<String, Object?> map) {
    return PosProductItem(
      id: map['id']! as int,
      categoryId: map['category_id']! as int,
      categoryName: map['category_name'] as String?,
      sku: map['sku']! as String,
      barcode: map['barcode'] as String?,
      name: map['name']! as String,
      sellingPrice: map['selling_price']! as int,
      stock: map['stock']! as int,
      minStock: map['min_stock']! as int,
    );
  }
}
