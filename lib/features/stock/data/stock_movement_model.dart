class StockMovementModel {
  const StockMovementModel({
    required this.id,
    required this.productId,
    this.productName,
    required this.userId,
    this.userName,
    required this.type,
    required this.quantity,
    required this.stockBefore,
    required this.stockAfter,
    this.referenceType,
    this.referenceId,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int productId;
  final String? productName;
  final int userId;
  final String? userName;
  final String type;
  final int quantity;
  final int stockBefore;
  final int stockAfter;
  final String? referenceType;
  final int? referenceId;
  final String? note;
  final String createdAt;
  final String updatedAt;

  factory StockMovementModel.fromMap(Map<String, Object?> map) {
    return StockMovementModel(
      id: map['id']! as int,
      productId: map['product_id']! as int,
      productName: map['product_name'] as String?,
      userId: map['user_id']! as int,
      userName: map['user_name'] as String?,
      type: map['type']! as String,
      quantity: map['quantity']! as int,
      stockBefore: map['stock_before']! as int,
      stockAfter: map['stock_after']! as int,
      referenceType: map['reference_type'] as String?,
      referenceId: map['reference_id'] as int?,
      note: map['note'] as String?,
      createdAt: map['created_at']! as String,
      updatedAt: map['updated_at']! as String,
    );
  }
}
