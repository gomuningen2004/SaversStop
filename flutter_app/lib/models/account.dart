class Account {
  const Account({
    required this.id,
    required this.name,
    required this.accountTypeId,
    required this.currentBalance,
    required this.active,
    this.classification,
  });

  final String id;
  final String name;
  final String accountTypeId;
  final double currentBalance;
  final bool active;
  final String? classification;

  factory Account.fromJson(Map<String, dynamic> json) {
    final accountType = json['account_types'];
    final classification = accountType is Map<String, dynamic>
        ? accountType['classification'] as String?
        : null;

    return Account(
      id: json['id'] as String,
      name: json['name'] as String,
      accountTypeId: json['account_type_id'] as String,
      currentBalance: _parseAmount(json['current_balance']),
      active: json['active'] as bool? ?? true,
      classification: classification,
    );
  }
}

double _parseAmount(Object? value) {
  if (value is num) return value.toDouble();
  final amount = double.tryParse(value?.toString() ?? '');
  if (amount == null) {
    throw const FormatException('Account balance is not a valid number.');
  }
  return amount;
}
