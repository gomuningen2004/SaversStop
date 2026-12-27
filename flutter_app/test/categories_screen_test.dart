import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/api/api_client.dart';
import 'package:flutter_app/screens/more_feature_screens.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart';

void main() {
  testWidgets('category flow shows filtered totals by account on a tablet',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final api = ApiClient(
      httpClient: MockClient((request) async {
        final response = switch (request.url.path) {
          '/api/categories' => {
              'categories': [
                {'id': 'food', 'name': 'Food', 'active': true},
                {'id': 'salary', 'name': 'Salary', 'active': true},
                {'id': 'unused', 'name': 'Unused', 'active': true},
              ],
            },
          '/api/accounts' => {
              'accounts': [
                {
                  'id': 'bank',
                  'name': 'Bank',
                  'account_type_id': 'bank',
                  'current_balance': 0,
                  'active': true,
                },
                {
                  'id': 'cash',
                  'name': 'Cash',
                  'account_type_id': 'cash',
                  'current_balance': 0,
                  'active': true,
                },
              ],
            },
          '/api/transactions' => {
              'transactions': [
                _transaction(
                  id: 'food-expense',
                  date: today,
                  accountId: 'bank',
                  categoryId: 'food',
                  amount: 120,
                  type: 'sent',
                ),
                _transaction(
                  id: 'food-refund',
                  date: today,
                  accountId: 'cash',
                  categoryId: 'food',
                  amount: 20,
                  type: 'received',
                ),
                _transaction(
                  id: 'salary',
                  date: today,
                  accountId: 'cash',
                  categoryId: 'salary',
                  amount: 1000,
                  type: 'received',
                ),
                _transaction(
                  id: 'transfer',
                  date: today,
                  accountId: 'bank',
                  categoryId: 'food',
                  amount: 500,
                  type: 'sent',
                  transferId: 'transfer-1',
                ),
                _transaction(
                  id: 'uncategorized',
                  date: today,
                  accountId: 'bank',
                  categoryId: null,
                  amount: 900,
                  type: 'received',
                ),
              ],
            },
          _ => <String, Object>{},
        };
        return http.Response(jsonEncode(response), 200);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: CategoriesScreen(api: api))),
    );
    await tester.pumpAndSettle();

    expect(find.text('₹1,020.00'), findsOneWidget);
    expect(find.text('₹120.00'), findsNWidgets(3));
    expect(find.byKey(const ValueKey('category-flow-unused')), findsNothing);
    expect(find.text('Bank'), findsOneWidget);
    expect(find.text('Cash'), findsNWidgets(2));
    final foodCard = find.byKey(const ValueKey('category-flow-food'));
    final salaryCard = find.byKey(const ValueKey('category-flow-salary'));
    expect(
      tester.getTopLeft(salaryCard).dx,
      lessThan(tester.getTopLeft(foodCard).dx),
    );

    await tester.tap(find.text('All accounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bank').last);
    await tester.pumpAndSettle();
    expect(foodCard, findsOneWidget);
    expect(salaryCard, findsNothing);
  });
}

Map<String, Object?> _transaction({
  required String id,
  required String date,
  required String accountId,
  required String? categoryId,
  required num amount,
  required String type,
  String? transferId,
}) =>
    {
      'id': id,
      'transaction_date': date,
      'account_id': accountId,
      'category_id': categoryId,
      'amount': amount,
      'type': type,
      'transfer_id': transferId,
    };
