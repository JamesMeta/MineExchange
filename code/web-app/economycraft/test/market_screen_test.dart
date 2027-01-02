// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/market_screen_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/classes/market_sort.dart';
import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/screens/market/market_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The market list, against a fake server that holds [listings]. The player's
/// colony (1) puts a 20% tariff on the other colony (2), which puts 50% on it.
void main() {
  var listings = <Map<String, Object?>>[];
  var usualPricesFail = false;
  var tariffsFail = false;
  var requests = <http.Request>[];

  Map<String, Object?> colony(int id, double taxRate) => {
    'id': id,
    'created_at': '2026-01-01T00:00:00Z',
    'name': 'Colony $id',
    'tax_rate': taxRate,
  };

  Map<String, Object?> player(int id, Map<String, Object?> colony) => {
    'id': id,
    'money': 500,
    'linked_colony': colony['id'],
    'linked_colony_details': colony,
  };

  final self = player(7, colony(1, 0.25));
  final other = player(8, colony(2, 0.05));

  Map<String, Object?> listing(
    String title, {
    int id = 1,
    double price = 10,
    bool isSell = true,
    bool isOwn = false,
  }) => {
    'id': id,
    'created_at': '2026-01-01T00:00:00Z',
    'name': title,
    'description': '',
    'price': price,
    'quantity': 10,
    'is_sell': isSell,
    'valid_market_items': {
      'id': 1,
      'created_at': '2026-01-01T00:00:00Z',
      'name': 'Cooked Beef',
      'minecraft_tag': 'minecraft:cooked_beef',
      'avatar_url': '',
    },
    'users': isOwn ? self : other,
  };

  (int, Object?) answer(http.Request request) {
    final query = request.url.queryParameters;
    const failure = (500, {'message': 'Server error'});
    return switch (request.url.pathSegments.last) {
      'users' => (200, query['id'] == 'eq.8' ? other : self),
      'tariffs' when tariffsFail => failure,
      'tariffs' => (
        200,
        [
          query.containsKey('company_id')
              ? {'company_id': 1, 'target_company_id': 2, 'rate': 0.2}
              : {'company_id': 2, 'target_company_id': 1, 'rate': 0.5},
        ],
      ),
      'get_usual_prices' when usualPricesFail => failure,
      'get_usual_prices' => (
        200,
        [
          {'market_item_id': 1, 'average_price': 8, 'sale_count': 4},
        ],
      ),
      'process_order' => (200, 12),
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
    listings = [];
    usualPricesFail = false;
    tariffsFail = false;
    requests = [];
  });

  Future<void> pumpMarket(WidgetTester tester, {double width = 1600}) async {
    tester.view.physicalSize = Size(width, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      observers: [appRouteObserver],
      routes: [GoRoute(path: '/', builder: (_, __) => const MarketScreen())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> sortBy(WidgetTester tester, MarketSort sort) async {
    await tester.tap(find.byType(DropdownButtonFormField<MarketSort>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(sort.label).last);
    await tester.pumpAndSettle();
  }

  double scrollOffset(WidgetTester tester) =>
      tester.widget<ListView>(find.byType(ListView)).controller!.offset;

  testWidgets('shows what the player pays and receives', (tester) async {
    listings = [
      listing('Steaks'),
      listing('Steaks wanted', id: 2, price: 17.5, isSell: false),
    ];
    await pumpMarket(tester);
    // The seller's 5% sales tax and the 20% tariff of the player's colony
    expect(find.text('\$12.50'), findsOneWidget);
    expect(find.text('per item, with tax'), findsOneWidget);
    expect(find.text('\$10.00 before tax'), findsOneWidget);
    expect(find.text('25% above average'), findsOneWidget);

    await tester.tap(find.text('Wanted'));
    await tester.pumpAndSettle();
    // The player's 25% sales tax and the 50% tariff of the buyer's colony
    expect(find.text('\$10.00'), findsOneWidget);
    expect(find.text('you receive per item'), findsOneWidget);
    expect(find.text('Buyer pays \$17.50'), findsOneWidget);
    expect(find.text('25% above average'), findsOneWidget);
  });

  testWidgets('shows the same price as the purchase window', (tester) async {
    listings = [listing('Steaks')];
    await pumpMarket(tester);
    await tester.tap(find.text('Steaks'));
    await tester.pumpAndSettle();
    expect(find.text('Total cost'), findsOneWidget);
    expect(find.text('\$12.50'), findsNWidgets(2));
  });

  testWidgets('own listings show the listed price', (tester) async {
    listings = [listing('My steaks', isOwn: true)];
    await pumpMarket(tester);
    expect(find.text('\$10.00'), findsOneWidget);
    expect(find.text('per item, before tax'), findsOneWidget);
  });

  testWidgets('still opens without taxes and usual prices', (tester) async {
    listings = [listing('Steaks')];
    tariffsFail = true;
    usualPricesFail = true;
    await pumpMarket(tester);
    expect(find.text('\$10.00'), findsOneWidget);
    expect(find.text('per item, before tax'), findsOneWidget);
    expect(find.textContaining('average'), findsNothing);
  });

  testWidgets('finds listings by their item\'s name', (tester) async {
    listings = [listing('TestMiner steaks')];
    await pumpMarket(tester);
    await tester.enterText(find.byType(TextField), 'Cooked beef');
    await tester.pumpAndSettle();
    expect(find.text('TestMiner steaks'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'stone');
    await tester.pumpAndSettle();
    expect(find.text('TestMiner steaks'), findsNothing);
  });

  testWidgets('a purchase keeps the scroll position, sorting does not', (
    tester,
  ) async {
    listings = [
      for (var i = 1; i <= 40; i++) listing('Steak $i', id: i, price: 1.0 * i),
    ];
    await pumpMarket(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    final offset = scrollOffset(tester);
    expect(offset, greaterThan(1000));

    final visible = find.textContaining(RegExp(r'^Steak \d+$')).hitTestable();
    await tester.tap(visible.at(1));
    await tester.pumpAndSettle();
    requests = [];
    await tester.tap(find.text('Buy Item'));
    await tester.pumpAndSettle();
    final paths = requests.map((request) => request.url.pathSegments.last);
    expect(paths, containsAllInOrder(['process_order', 'products']));
    expect(scrollOffset(tester), offset);

    await sortBy(tester, MarketSort.highestPrice);
    expect(scrollOffset(tester), 0);
    expect(find.text('Steak 40'), findsOneWidget);
  });

  testWidgets('the controls fit a narrow window', (tester) async {
    listings = [listing('Steaks')];
    await pumpMarket(tester, width: 800);
    expect(find.text('Newest'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
