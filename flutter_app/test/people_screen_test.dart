import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/api/api_client.dart';
import 'package:flutter_app/screens/more_feature_screens.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('accepts a payment matching the rounded outstanding balance',
      (tester) async {
    final people = [
      {
        'id': 'person-1',
        'name': 'Alex',
        'active': true,
        'created_at': '2026-01-01T00:00:00',
      },
    ];
    final interactions = [
      {
        'person_id': 'person-1',
        'amount': 265.46,
        'type': 'owed_to_me',
        'interaction_date': '2026-01-01T00:00:00',
      },
      {
        'person_id': 'person-1',
        'amount': 125.52,
        'type': 'owed_to_me',
        'interaction_date': '2026-01-01T00:00:00',
      },
      {
        'person_id': 'person-1',
        'amount': 2.02,
        'type': 'owed_to_me',
        'interaction_date': '2026-01-01T00:00:00',
      },
    ];
    Map<String, dynamic>? recordedPayment;
    final api = ApiClient(
      httpClient: MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/api/people') {
          return http.Response(jsonEncode({'people': people}), 200);
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/debt-interactions') {
          return http.Response(jsonEncode({'interactions': interactions}), 200);
        }
        if (request.method == 'POST' &&
            request.url.path == '/api/debt-interactions') {
          recordedPayment = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
              jsonEncode({'interaction': recordedPayment}), 201);
        }
        return http.Response('{}', 200);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: PeopleScreen(api: api))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record payment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '393.00');
    await tester.tap(find.widgetWithText(FilledButton, 'Record'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(recordedPayment?['amount'], 393);
    expect(recordedPayment?['type'], 'payment_received');
    expect(
      find.text('Payment cannot exceed the outstanding balance.'),
      findsNothing,
    );
  });

  testWidgets('person and IOU dialogs can be opened and dismissed safely',
      (tester) async {
    final people = <Map<String, Object?>>[
      {
        'id': 'person-1',
        'name': 'Alex',
        'active': true,
        'created_at': '2026-01-01T00:00:00',
      },
    ];
    final interactions = <Map<String, Object?>>[];
    final api = ApiClient(
      httpClient: MockClient((request) async {
        Object response;
        if (request.method == 'GET' && request.url.path == '/api/people') {
          response = {'people': people};
        } else if (request.method == 'GET' &&
            request.url.path == '/api/debt-interactions') {
          response = {'interactions': interactions};
        } else if (request.method == 'POST' &&
            request.url.path == '/api/people') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final person = <String, Object?>{
            'id': 'person-${people.length + 1}',
            'name': body['name'] as String,
            'active': true,
            'created_at': '2026-01-01T00:00:00',
          };
          people.add(person);
          response = person;
        } else if (request.method == 'POST' &&
            request.url.path == '/api/debt-interactions') {
          response = {'interaction': {}};
        } else {
          response = <String, Object>{};
        }
        return http.Response(jsonEncode(response), 200);
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: PeopleScreen(api: api))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add person'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Jordan');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Jordan'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add IOU'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '25');
    await tester.enterText(find.byType(TextField).last, 'Lunch');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Jordan'), findsOneWidget);
  });
}
