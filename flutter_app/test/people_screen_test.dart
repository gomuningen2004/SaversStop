import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/api/api_client.dart';
import 'package:flutter_app/screens/more_feature_screens.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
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
