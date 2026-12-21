import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/api/api_client.dart';
import 'package:flutter_app/screens/transactions_screen.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('transactions and self transfers paginate independently',
      (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = DateTime.now();
    final transactionDate = '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    final dateLabel = DateFormat('d MMM yyyy').format(today);
    final transactions = <Map<String, Object?>>[
      for (var index = 0; index < 11; index++)
        {
          'id': 'regular-$index',
          'transaction_date': transactionDate,
          'account_id': 'account-id',
          'amount': 10,
          'type': 'sent',
          'reason': 'Regular $index',
        },
      for (var index = 0; index < 11; index++) ...[
        {
          'id': 'transfer-sent-$index',
          'transaction_date': transactionDate,
          'account_id': 'account-id',
          'amount': 20,
          'type': 'sent',
          'reason': 'Transfer out $index',
          'transfer_id': 'transfer-$index',
        },
        {
          'id': 'transfer-received-$index',
          'transaction_date': transactionDate,
          'account_id': 'other-account-id',
          'amount': 20,
          'type': 'received',
          'reason': 'Transfer in $index',
          'transfer_id': 'transfer-$index',
        },
      ],
    ];
    final api = ApiClient(
      httpClient: MockClient((request) async {
        final response = switch (request.url.path) {
          '/api/transactions' => {'transactions': transactions},
          '/api/accounts' => {'accounts': []},
          '/api/categories' => {'categories': []},
          _ => <String, Object>{},
        };
        return http.Response(jsonEncode(response), 200);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: TransactionsScreen(api: api)),
    );
    await tester.pumpAndSettle();

    final transactionPagination =
        find.byKey(const ValueKey('transactions-pagination'));
    expect(
      find.descendant(
        of: transactionPagination,
        matching: find.text('Page 1 of 2'),
      ),
      findsOneWidget,
    );
    final transferPagination =
        find.byKey(const ValueKey('transfers-pagination'));
    expect(
      find.descendant(
        of: transferPagination,
        matching: find.text('Page 1 of 2'),
      ),
      findsOneWidget,
    );
    expect(find.text(dateLabel), findsNWidgets(2));
    expect(find.text('Regular 10'), findsNothing);

    final transactionNextButton = find.descendant(
      of: transactionPagination,
      matching: find.byTooltip('Next page'),
    );
    await tester.ensureVisible(transactionNextButton);
    await tester.tap(transactionNextButton);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: transactionPagination,
        matching: find.text('Page 2 of 2'),
      ),
      findsOneWidget,
    );
    expect(find.text('Regular 10'), findsOneWidget);

    final transferNextButton = find.descendant(
      of: transferPagination,
      matching: find.byTooltip('Next page'),
    );
    await tester.ensureVisible(transferNextButton);
    await tester.tap(transferNextButton);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: transferPagination,
        matching: find.text('Page 2 of 2'),
      ),
      findsOneWidget,
    );
  });
}
