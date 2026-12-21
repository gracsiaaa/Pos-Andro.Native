class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.userId,
    this.userName,
    required this.invoiceNumber,
    this.checkoutKey,
    required this.date,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.paidAmount,
    required this.changeAmount,
    required this.paymentMethod,
    required this.status,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int userId;
  final String? userName;
  final String invoiceNumber;
  final String? checkoutKey;
  final String date;
  final int subtotal;
  final int discount;
  final int tax;
  final int total;
  final int paidAmount;
  final int changeAmount;
  final String paymentMethod;
  final String status;
  final String? note;
  final String createdAt;
  final String updatedAt;

  bool get isCompleted => status == 'completed';
  bool get isVoided => status == 'voided';

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    return TransactionModel(
      id: map['id']! as int,
      userId: map['user_id']! as int,
      userName: map['user_name'] as String?,
      invoiceNumber: map['invoice_number']! as String,
      checkoutKey: map['checkout_key'] as String?,
      date: map['date']! as String,
      subtotal: map['subtotal']! as int,
      discount: map['discount']! as int,
      tax: map['tax']! as int,
      total: map['total']! as int,
      paidAmount: map['paid_amount']! as int,
      changeAmount: map['change_amount']! as int,
      paymentMethod: map['payment_method']! as String,
      status: map['status']! as String,
      note: map['note'] as String?,
      createdAt: map['created_at']! as String,
      updatedAt: map['updated_at']! as String,
    );
  }
}

class TransactionDetailModel {
  const TransactionDetailModel({
    required this.id,
    required this.transactionId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.purchasePrice,
    required this.discount,
    required this.subtotal,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int transactionId;
  final int productId;
  final String productName;
  final int quantity;
  final int unitPrice;
  final int purchasePrice;
  final int discount;
  final int subtotal;
  final String createdAt;
  final String updatedAt;

  factory TransactionDetailModel.fromMap(Map<String, Object?> map) {
    return TransactionDetailModel(
      id: map['id']! as int,
      transactionId: map['transaction_id']! as int,
      productId: map['product_id']! as int,
      productName: map['product_name']! as String,
      quantity: map['quantity']! as int,
      unitPrice: map['unit_price']! as int,
      purchasePrice: map['purchase_price']! as int,
      discount: map['discount']! as int,
      subtotal: map['subtotal']! as int,
      createdAt: map['created_at']! as String,
      updatedAt: map['updated_at']! as String,
    );
  }
}

class CheckoutItemInput {
  const CheckoutItemInput({
    required this.productId,
    required this.quantity,
    this.expectedUnitPrice,
    this.discount = 0,
  });

  final int productId;
  final int quantity;
  final int? expectedUnitPrice;
  final int discount;
}

class TransactionWithDetails {
  const TransactionWithDetails({
    required this.transaction,
    required this.details,
  });

  final TransactionModel transaction;
  final List<TransactionDetailModel> details;
}
