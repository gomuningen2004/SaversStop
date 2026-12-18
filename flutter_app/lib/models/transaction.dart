class Transaction {
  const Transaction({
    required this.id,
    required this.transactionDate,
    required this.accountId,
    required this.amount,
    required this.type,
    this.reason,
    this.categoryId,
    this.transferId,
    this.createdAt,
  });

  final String id;
  final DateTime transactionDate;
  final DateTime? createdAt;
  final String accountId;
  final String? categoryId;
  final String? transferId;
  final double amount;
  final String type;
  final String? reason;

  factory Transaction.fromJson(Map<String, dynamic> json) {
    final createdAtValue = json['created_at'];
    return Transaction(
      id: json['id'] as String,
      transactionDate: DateTime.parse(json['transaction_date'] as String),
      createdAt:
          createdAtValue is String ? DateTime.parse(createdAtValue) : null,
      accountId: json['account_id'] as String,
      categoryId: json['category_id'] as String?,
      transferId: json['transfer_id'] as String?,
      amount: _parseAmount(json['amount']),
      type: json['type'] as String,
      reason: json['reason'] as String?,
    );
  }
}

double _parseAmount(Object? value) {
  if (value is num) return value.toDouble();
  final amount = double.tryParse(value?.toString() ?? '');
  if (amount == null) {
    throw const FormatException('Transaction amount is not a valid number.');
  }
  return amount;
}
