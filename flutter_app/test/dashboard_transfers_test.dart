import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/api/api_client.dart';
import 'package:flutter_app/screens/dashboard_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('recent self-transfers show source and destination accounts',
      (tester) async {
    final today = DateTime.now();
    final date = '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    final api = ApiClient(
      httpClient: MockClient((request) async {
        final response = switch (request.url.path) {
          '/api/accounts' => {
              'accounts': [
                {
                  'id': 'axis',
                  'name': 'Axis Bank',
                  'account_type_id': 'bank',
                  'current_balance': 1000,
                  'active': true,
                },
                {
                  'id': 'sbi',
                  'name': 'SBI Bank',
                  'account_type_id': 'bank',
                  'current_balance': 2000,
                  'active': true,
                },
              ],
            },
          '/api/transactions' => {
              'transactions': [
                {
                  'id': 'transfer-out',
                  'transaction_date': date,
                  'account_id': 'axis',
                  'amount': 500,
                  'type': 'sent',
                  'reason': 'Transaction',
                  'transfer_id': 'transfer-id',
                },
                {
                  'id': 'transfer-in',
                  'transaction_date': date,
                  'account_id': 'sbi',
                  'amount': 500,
                  'type': 'received',
                  'reason': 'Transaction',
                  'transfer_id': 'transfer-id',
                },
              ],
            },
          _ => <String, Object>{},
        };
        return http.Response(jsonEncode(response), 200);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: DashboardScreen(api: api)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Axis Bank → SBI Bank'), findsOneWidget);
    expect(find.textContaining('Self transfer ·'), findsOneWidget);
    expect(find.text('Transaction'), findsNothing);
  });
}
