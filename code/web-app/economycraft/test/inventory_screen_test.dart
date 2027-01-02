// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/inventory_screen_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/screens/inventory/view_inventory_screen.dart';
import 'package:economycraft/screens/inventory/widgets/inventory_item_grid_tile.dart';
import 'package:economycraft/screens/inventory/widgets/widgets/inventory_item_dialog_widget.dart';
import 'package:economycraft/screens/market/widgets/new_product_listing_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The inventory screen, against a fake server.
void main() {
  Map<String, Object?> row(int id, String name, int quantity) => {
    'id': id,
    'created_at': '2026-01-01T00:00:00Z',
    'quantity': quantity,
    'user_id': 7,
    'valid_market_items': {
      'id': id,
      'created_at': '2026-01-01T00:00:00Z',
      'name': name,
      'minecraft_tag': 'minecraft:${name.toLowerCase()}',
      'avatar_url': '',
    },
  };

  final inventory = [
    row(1, 'Dirt', 412),
    row(2, 'Stone', 0),
    {...row(3, '', 5), 'valid_market_items': null},
  ];

  http.Response respond(http.Request request) {
    final body = switch (request.url.pathSegments.last) {
      'users' => {'id': 7, 'money': 500},
      'inventory' => inventory,
      _ => const [],
    };
    return http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }

  String encodePart(Map<String, Object> part) =>
      base64Url.encode(utf8.encode(jsonEncode(part))).replaceAll('=', '');

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://localhost',
      anonKey: 'test',
      httpClient: MockClient((request) async => respond(request)),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
    final expiresAt =
        DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/
        1000;
    final token =
        '${encodePart({'alg': 'HS256', 'typ': 'JWT'})}.'
        '${encodePart({'sub': 'user', 'exp': expiresAt})}.c2ln';
    await Supabase.instance.client.auth.recoverSession(
      jsonEncode({
        'access_token': token,
        'refresh_token': 'refresh',
        'token_type': 'bearer',
        'expires_in': 86400,
        'expires_at': expiresAt,
        'user': {
          'id': 'user',
          'aud': 'authenticated',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, __) => const ViewInventoryScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('amounts are shown in full at 1280 px', (tester) async {
    await pumpScreen(tester);

    final amount = find.text('x412');
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: amount, matching: find.byType(RichText)),
    );
    expect(paragraph.didExceedMaxLines, isFalse);
    // Not shrunk either: the tile is wide enough
    expect(tester.getRect(amount).width, closeTo(paragraph.size.width, 0.1));
    expect(
      tester.getSize(find.byType(InventoryItemGridTile).first).width,
      greaterThan(100),
    );
  });

  testWidgets('there is one refresh button', (tester) async {
    await pumpScreen(tester);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });

  for (final (amount, canSell) in [
    ('x412', true),
    ('x0', false),
    ('x5', false),
  ]) {
    testWidgets('the item with $amount can be sold: $canSell', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.text(amount));
      await tester.pumpAndSettle();

      expect(find.byType(InventoryItemDialogWidget), findsOneWidget);
      expect(find.text('Sell'), canSell ? findsOneWidget : findsNothing);
      expect(find.text('Buy'), findsNothing);
    });
  }

  testWidgets('Sell opens the new listing form filled in', (tester) async {
    await pumpScreen(tester);
    await tester.tap(find.text('x412'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sell'));
    await tester.pumpAndSettle();

    expect(find.byType(InventoryItemDialogWidget), findsNothing);
    final form = find.byType(NewProductListingDialog);
    expect(form, findsOneWidget);
    expect(find.textContaining('Selling Mode'), findsOneWidget);
    expect(find.text('Change Item'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Dirt'), findsOneWidget);
    expect(find.widgetWithText(TextField, '412'), findsOneWidget);
  });
}
