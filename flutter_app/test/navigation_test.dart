import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/api/api_client.dart';
import 'package:flutter_app/screens/app_shell.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('tablet layout uses a navigation rail', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
        home: AppShell(
          api: api,
          onSignOut: () async {},
          themeMode: ThemeMode.system,
          themePreferenceError: null,
          onThemeModeChanged: (mode) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Accounts'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Net worth'), findsOneWidget);
  });

  testWidgets(
      'bottom navigation opens dashboard, accounts, transactions, and more',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var selectedTheme = ThemeMode.system;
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
        home: AppShell(
          api: api,
          onSignOut: () async {},
          themeMode: ThemeMode.system,
          themePreferenceError: null,
          onThemeModeChanged: (mode) async => selectedTheme = mode,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your money'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('SaversStop'),
      ),
      findsNothing,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Accounts'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Net worth'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Accounts'),
      ),
      findsNothing,
    );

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
    expect(find.text('In and out by category'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Categories'),
      ),
      findsNothing,
    );

    await tester.tap(find.byTooltip('Back to More'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Use device setting'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<ThemeMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();
    expect(selectedTheme, ThemeMode.dark);
  });
}

http.Response httpResponse(Map<String, Object> body) =>
    http.Response(jsonEncode(body), 200);
