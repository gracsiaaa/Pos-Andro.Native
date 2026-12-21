class CashTransactionModel {
  const CashTransactionModel({
    required this.id,
    required this.userId,
    this.userName,
    required this.type,
    required this.amount,
    required this.description,
    this.referenceType,
    this.referenceId,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int userId;
  final String? userName;
  final String type;
  final int amount;
  final String description;
  final String? referenceType;
  final int? referenceId;
  final String date;
  final String createdAt;
  final String updatedAt;

  bool get isCashIn => type == 'in';

  factory CashTransactionModel.fromMap(Map<String, Object?> map) {
    return CashTransactionModel(
      id: map['id']! as int,
      userId: map['user_id']! as int,
      userName: map['user_name'] as String?,
      type: map['type']! as String,
      amount: map['amount']! as int,
      description: map['description']! as String,
      referenceType: map['reference_type'] as String?,
      referenceId: map['reference_id'] as int?,
      date: map['date']! as String,
      createdAt: map['created_at']! as String,
      updatedAt: map['updated_at']! as String,
    );
  }
}
