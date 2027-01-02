// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/new_listing_form_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/screens/market/market_screen.dart';
import 'package:economycraft/screens/market/widgets/new_product_listing_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// What a player can sell, in the new listing form and when selling to a buy
/// listing, against a fake server. The player holds 10 dirt.
void main() {
  var undelivered = <Map<String, Object?>>[];
  var listings = <Map<String, Object?>>[];
  var ordersFail = false;
  var requests = <http.Request>[];

  Map<String, Object?> item(int id, String name) => {
    'id': id,
    'created_at': '2026-01-01T00:00:00Z',
    'name': name,
    'minecraft_tag': 'minecraft:${name.toLowerCase()}',
    'avatar_url': '',
  };

  Map<String, Object?> listing({
    required int owner,
    required int quantity,
    required bool isSell,
  }) => {
    'id': owner * 100 + quantity,
    'created_at': '2026-01-01T00:00:00Z',
    'name': 'Dirt deal',
    'description': '',
    'price': 2.5,
    'quantity': quantity,
    'is_sell': isSell,
    'valid_market_items': item(1, 'Dirt'),
    'users': {'id': owner},
  };

  (int, Object?) answer(http.Request request) {
    final query = request.url.queryParameters;
    return switch (request.url.pathSegments.last) {
      'users' => (200, {'id': 7, 'money': 500}),
      'inventory' => (
        200,
        [
          {
            'id': 1,
            'created_at': '2026-01-01T00:00:00Z',
            'quantity': 10,
            'user_id': 7,
            'valid_market_items': item(1, 'Dirt'),
          },
        ],
      ),
      'orders' =>
        ordersFail ? (500, {'message': 'Server error'}) : (200, undelivered),
      'process_order' => (200, 12),
      'products' when request.method == 'POST' => (201, {'id': 50}),
      'products' when query['select'] == 'price' => (
        200,
        [
          {'price': 1.25},
        ],
      ),
      'products' => (200, listings),
      _ => (200, const []),
    };
  }

  http.Response respond(http.Request request) {
    requests.add(request);
    final (status, body) = answer(request);
    return http.Response(
      jsonEncode(body),
      status,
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

  setUp(() {
    undelivered = [];
    listings = [];
    ordersFail = false;
    requests = [];
  });

  const screenKey = Key('screen');
  final dirt = MarketItem.fromMap(item(1, 'Dirt'));

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1600, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      observers: [appRouteObserver],
      routes: [GoRoute(path: '/', builder: (_, __) => screen)],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> pumpForm(
    WidgetTester tester, {
    bool isSell = true,
    MarketItem? initialItem,
    int? initialQuantity,
  }) async {
    final items = Future.value([
      for (final (id, name) in [(3, 'stone'), (2, 'Apple'), (1, 'Dirt')])
        MarketItem.fromMap(item(id, name)),
    ]);
    await pump(tester, const Scaffold(body: SizedBox(key: screenKey)));
    showDialog<bool>(
      context: tester.element(find.byKey(screenKey)),
      builder:
          (_) => NewProductListingDialog(
            validMarketItems: items,
            initialIsSell: isSell,
            initialMarketItem: initialItem,
            initialQuantity: initialQuantity,
          ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> post(WidgetTester tester, String button) async {
    await tester.tap(find.text(button));
    await tester.pump();
  }

  bool wasPosted() => requests.any(
    (request) =>
        request.method == 'POST' && request.url.path.endsWith('/products'),
  );

  testWidgets('items are sorted by name', (tester) async {
    await pumpForm(tester);
    final tops = [
      for (final name in ['Apple', 'Dirt', 'stone'])
        tester.getTopLeft(find.text(name)).dy,
    ];
    expect(tops, [...tops]..sort());
  });

  testWidgets('sold and listed items can not be listed again', (tester) async {
    undelivered = [
      {'market_item_id': 1, 'quantity': 2},
      {'market_item_id': 1, 'quantity': 1},
      {'market_item_id': 2, 'quantity': 9},
    ];
    listings = [
      listing(owner: 7, quantity: 4, isSell: true),
      listing(owner: 7, quantity: 90, isSell: false),
    ];
    await pumpForm(tester, initialItem: dirt, initialQuantity: 10);

    expect(
      find.text(
        'You have 10: 3 already sold, 4 on your sell listings, 3 available.',
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextField, '3'), findsOneWidget);

    await tester.enterText(field('Unit Price *'), '2');
    await tester.enterText(field('Quantity *'), '4');
    await post(tester, 'Post Sell Listing');
    expect(find.text('You only have 3 available to sell.'), findsOneWidget);
    expect(wasPosted(), isFalse);

    await tester.enterText(field('Quantity *'), '3');
    await post(tester, 'Post Sell Listing');
    await tester.pumpAndSettle();
    expect(wasPosted(), isTrue);
    expect(find.byType(NewProductListingDialog), findsNothing);
  });

  testWidgets('selling waits for the stock and can be retried', (tester) async {
    ordersFail = true;
    await pumpForm(tester, initialItem: dirt, initialQuantity: 10);
    expect(find.text('Could not check how many you can sell.'), findsOneWidget);
    await tester.enterText(field('Unit Price *'), '2');
    await post(tester, 'Post Sell Listing');
    expect(wasPosted(), isFalse);

    ordersFail = false;
    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('You have 10 available.'), findsOneWidget);
  });

  testWidgets('a buy listing shows its cost and may exceed the balance', (
    tester,
  ) async {
    await pumpForm(tester, isSell: false, initialItem: dirt);
    expect(find.text(r'$500.00'), findsOneWidget);

    await tester.enterText(field('Unit Price *'), '2.50');
    await tester.enterText(field('Quantity *'), '200');
    await tester.pump();
    expect(find.text(r'$500.00'), findsNWidgets(2));
    expect(find.textContaining('more than you have'), findsNothing);

    await tester.enterText(field('Quantity *'), '201');
    await tester.pump();
    expect(find.text(r'$502.50'), findsOneWidget);
    expect(find.textContaining('more than you have'), findsOneWidget);

    await post(tester, 'Post Buy Listing');
    await tester.pumpAndSettle();
    expect(wasPosted(), isTrue);
    expect(find.byType(NewProductListingDialog), findsNothing);
  });

  testWidgets('picking an item asks for one price only', (tester) async {
    await pumpForm(tester, isSell: false);
    requests = [];
    await tester.tap(find.text('Dirt'));
    await tester.pumpAndSettle();

    expect(find.text(r'$1.25'), findsOneWidget);
    final query =
        requests
            .singleWhere((request) => request.url.path.endsWith('/products'))
            .url
            .queryParameters;
    expect(query['limit'], '1');
    expect(query['market_item_id'], 'eq.1');
  });

  Future<void> openBuyListing(WidgetTester tester) async {
    listings = [listing(owner: 8, quantity: 9, isSell: false)];
    await pump(tester, const MarketScreen());
    await tester.tap(find.text('Sell Items'));
    await tester.pumpAndSettle();
  }

  testWidgets('undelivered sales can not be sold to a buy listing', (
    tester,
  ) async {
    undelivered = [
      {'market_item_id': 1, 'quantity': 8},
    ];
    await openBuyListing(tester);
    expect(find.text('Can fulfill 2 / 9 (2 available)'), findsOneWidget);

    await tester.tap(find.text('Dirt deal'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('You have 10: 8 already sold, 2 available'),
      findsOneWidget,
    );
    await tester.tap(find.text('Sell Item'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('Sold. Deliver it from the Orders screen.'),
      findsOneWidget,
    );
  });

  testWidgets('everything sold leaves nothing to sell', (tester) async {
    undelivered = [
      {'market_item_id': 1, 'quantity': 12},
    ];
    await openBuyListing(tester);
    expect(find.text('None left to sell'), findsOneWidget);
    await tester.tap(find.text('Dirt deal'));
    await tester.pumpAndSettle();
    expect(find.textContaining('already sold all you have'), findsOneWidget);
  });
}
