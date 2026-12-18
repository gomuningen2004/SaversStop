import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/api/api_client.dart';
import 'package:flutter_app/screens/app_shell.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
      'bottom navigation opens dashboard, accounts, transactions, and more',
      (tester) async {
    final api = ApiClient(
      httpClient: MockClient((request) async {
        final response = switch (request.url.path) {
          '/api/accounts' => {'accounts': []},
          '/api/transactions' => {'transactions': []},
          '/api/categories' => {'categories': []},
          _ => <String, Object>{},
        };
        return httpResponse(response);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(api: api, onSignOut: () async {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your money'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Accounts'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Net worth'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Transactions'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('View your income, expenses and transfers.'),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('More'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Recurring transactions'), findsOneWidget);

    await tester.tap(find.text('Categories'));
    await tester.pumpAndSettle();
    expect(find.text('No categories found.'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);
  });
}

http.Response httpResponse(Map<String, Object> body) =>
    http.Response(jsonEncode(body), 200);
