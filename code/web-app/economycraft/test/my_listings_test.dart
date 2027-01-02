// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/my_listings_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/classes/listing_update_result.dart';
import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/order_placement_result.dart';
import 'package:economycraft/screens/market/market_screen.dart';
import 'package:economycraft/screens/market/my_listings_screen.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The player's own listings, against a fake server that holds [listings].
/// Edits and removals answer with [changedRows], the rows they matched.
void main() {
  var listings = <Map<String, Object?>>[];
  var changedRows = <Map<String, Object?>>[];
  var failsToChange = false;
  (int, Object?) Function() orderReply = () => (200, 12);
  var requests = <http.Request>[];

  (int, Object?) answer(http.Request request) {
    final name = request.url.pathSegments.last;
    if (name == 'process_order') return orderReply();
    if (name == 'users') {
      return (200, {'id': 7, 'money': 500});
    }
    if (name != 'products') return (200, const []);
    if (request.method != 'GET') {
      return failsToChange
          ? (500, {'message': 'Server error'})
          : (200, changedRows);
    }
    final wantsOne = request.url.queryParameters.containsKey('id');
    return (200, wantsOne ? listings.firstOrNull : listings);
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

  Iterable<http.Request> sent(String method) => requests.where(
    (request) =>
        request.method == method && request.url.path.endsWith('/products'),
  );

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

  Map<String, Object?> listing({
    int id = 3,
    String name = 'Cheap dirt',
    int quantity = 10,
    bool isSell = true,
    List<int> openOrders = const [],
  }) => {
    'id': id,
    'created_at': '2026-01-01T00:00:00Z',
    'name': name,
    'description': 'Fresh',
    'price': 2.5,
    'quantity': quantity,
    'is_sell': isSell,
    'valid_market_items': {
      'id': 1,
      'created_at': '2026-01-01T00:00:00Z',
      'name': 'Dirt',
      'minecraft_tag': 'minecraft:dirt',
      'avatar_url': '',
    },
    'users': {'id': 7},
    'open_orders': [
      for (final quantity in openOrders) {'quantity': quantity},
    ],
  };

  setUp(() {
    listings = [
      listing(openOrders: [3, 1]),
      listing(id: 4, name: 'Dirt wanted', quantity: 0, isSell: false),
    ];
    changedRows = [
      {'id': 3},
    ];
    failsToChange = false;
    orderReply = () => (200, 12);
    requests = [];
  });

  group('the service', () {
    Future<ListingUpdateResult> update() =>
        SupabaseHelper.product.updateProduct(
          productId: 3,
          name: 'Dirt',
          description: '',
          price: 3,
          quantity: 8,
          expectedQuantity: 10,
        );

    test('only loads the player\'s listings', () async {
      final loaded = await SupabaseHelper.product.getMyListings();
      expect(loaded!.first.openOrderQuantity, 4);
      final query = sent('GET').single.url.queryParameters;
      expect(query['user_id'], 'eq.7');
      expect(query['open_orders.complete'], 'eq.false');
    });

    test(
      'only edits the player\'s listing if its stock is unchanged',
      () async {
        expect(await update(), ListingUpdateResult.saved);
        final request = sent('PATCH').single;
        final query = request.url.queryParameters;
        expect(query['id'], 'eq.3');
        expect(query['user_id'], 'eq.7');
        expect(query['quantity'], 'eq.10');
        expect(jsonDecode(request.body), {
          'name': 'Dirt',
          'description': '',
          'price': 3,
          'quantity': 8,
        });
      },
    );

    test('tells a changed listing from a failed edit', () async {
      changedRows = [];
      // Same quantity, so the database refused the edit for another reason
      expect(await update(), ListingUpdateResult.failed);

      listings = [listing(quantity: 6)];
      expect(await update(), ListingUpdateResult.listingChanged);

      failsToChange = true;
      expect(await update(), ListingUpdateResult.failed);
    });

    test('reports whether a listing was removed', () async {
      expect(await SupabaseHelper.product.deleteProduct(3), isTrue);
      expect(sent('DELETE').single.url.queryParameters['user_id'], 'eq.7');

      changedRows = [];
      expect(await SupabaseHelper.product.deleteProduct(3), isFalse);

      failsToChange = true;
      expect(await SupabaseHelper.product.deleteProduct(3), isFalse);
    });

    test('orders at the price the player was shown', () async {
      Future<OrderPlacementResult> order() => SupabaseHelper.order.placeOrder(
        productId: 3,
        quantity: 2,
        expectedPrice: 2.5,
      );
      (int, Object?) rejected(String? hint) => (
        400,
        {'code': 'P0001', 'message': 'Rejected', 'hint': hint},
      );

      expect(await order(), OrderPlacementResult.placed);
      expect(jsonDecode(requests.single.body), {
        'p_product_id': 3,
        'p_quantity': 2,
        'p_expected_price': 2.5,
      });

      orderReply = () => rejected('price_changed');
      expect(await order(), OrderPlacementResult.priceChanged);
      orderReply = () => rejected(null);
      expect(await order(), OrderPlacementResult.failed);
      orderReply = () => throw http.ClientException('Connection lost');
      expect(await order(), OrderPlacementResult.unconfirmed);
    });
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    String location = '/home/market/my_listings',
  }) async {
    tester.view.physicalSize = const Size(1800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: location,
      observers: [appRouteObserver],
      routes: [
        GoRoute(
          path: '/home/market',
          builder: (_, __) => const MarketScreen(),
          routes: [
            GoRoute(
              path: 'my_listings',
              builder: (_, __) => const MyListingsScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  group('the page', () {
    testWidgets('splits selling from buying', (tester) async {
      await pumpApp(tester);
      expect(find.text('Cheap dirt'), findsOneWidget);
      expect(find.textContaining('4 in open orders'), findsOneWidget);
      expect(find.text('Dirt wanted'), findsNothing);

      await tester.tap(find.text('Buying'));
      await tester.pumpAndSettle();
      expect(find.text('Cheap dirt'), findsNothing);
      expect(find.text('Dirt wanted'), findsOneWidget);
      expect(find.text('Fulfilled'), findsOneWidget);
    });

    testWidgets('saves an edited price', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.textContaining('4 more in open orders'), findsOneWidget);

      final priceField = find.widgetWithText(TextField, '2.50');
      await tester.enterText(priceField, '0');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(find.textContaining('valid price'), findsOneWidget);
      expect(sent('PATCH'), isEmpty);

      await tester.enterText(find.widgetWithText(TextField, '0'), '4.75');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(jsonDecode(sent('PATCH').single.body)['price'], 4.75);
      expect(find.text('Listing updated.'), findsOneWidget);
      expect(find.text('Edit Listing'), findsNothing);
    });

    testWidgets('keeps the edit open when saving fails', (tester) async {
      failsToChange = true;
      await pumpApp(tester);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Could not save your changes'),
        findsOneWidget,
      );
      expect(find.text('Edit Listing'), findsOneWidget);
    });

    testWidgets('removes a listing only once confirmed', (tester) async {
      await pumpApp(tester);
      Future<void> tapRemove() async {
        await tester.tap(find.text('Remove').last);
        await tester.pumpAndSettle();
      }

      await tapRemove();
      expect(find.textContaining('still have to deliver 4'), findsOneWidget);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(sent('DELETE'), isEmpty);

      await tapRemove();
      listings = [];
      await tapRemove();
      expect(sent('DELETE'), hasLength(1));
      expect(find.text('"Cheap dirt" was removed.'), findsOneWidget);
      expect(find.text('You are not selling anything.'), findsOneWidget);
    });
  });

  testWidgets('the market reloads after My Listings, not after a dialog', (
    tester,
  ) async {
    await pumpApp(tester, location: '/home/market');
    requests = [];

    await tester.tap(find.text('How It Works'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(requests, isEmpty);

    await tester.tap(find.text('My Listings'));
    await tester.pumpAndSettle();
    expect(find.byType(MyListingsScreen), findsOneWidget);
    listings = [listing(name: 'Renamed dirt')];
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Renamed dirt'), findsOneWidget);
  });
}
