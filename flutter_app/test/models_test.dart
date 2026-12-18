import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/models/account.dart';
import 'package:flutter_app/models/transaction.dart';

void main() {
  group('Account.fromJson', () {
    test('parses string balances and account classification', () {
      final account = Account.fromJson({
        'id': 'account-id',
        'name': 'Savings',
        'account_type_id': 'type-id',
        'current_balance': '1250.50',
        'active': true,
        'account_types': {'classification': 'asset'},
      });

      expect(account.currentBalance, 1250.50);
      expect(account.classification, 'asset');
    });

    test('rejects invalid balances', () {
      expect(
        () => Account.fromJson({
          'id': 'account-id',
          'name': 'Savings',
          'account_type_id': 'type-id',
          'current_balance': 'not-money',
          'active': true,
        }),
        throwsFormatException,
      );
    });
  });

  test('Transaction.fromJson parses the API date and amount fields', () {
    final transaction = Transaction.fromJson({
      'id': 'transaction-id',
      'transaction_date': '2026-01-15T00:00:00',
      'created_at': '2026-01-15T10:30:00Z',
      'account_id': 'account-id',
      'amount': '250.75',
      'type': 'received',
      'reason': 'Salary',
    });

    expect(transaction.amount, 250.75);
    expect(transaction.type, 'received');
    expect(transaction.reason, 'Salary');
    expect(transaction.createdAt, isNotNull);
  });
}
