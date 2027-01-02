// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/failure_reasons_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/classes/loan_creation_result.dart';
import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/order_placement_result.dart';
import 'package:economycraft/common_widgets/inline_error_message.dart';
import 'package:economycraft/screens/loan/create/create_loan_screen.dart';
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

/// Answers a database function call, or throws to drop the connection.
typedef _Reply = (int, Object?) Function();

/// What the database sends when a function raises an exception.
_Reply _rejected([String? hint]) =>
    () => (400, {'code': 'P0001', 'message': 'Rejected', 'hint': hint});

(int, Object?) _dropped() => throw http.ClientException('Connection lost');

/// Orders and loans that are refused, against a fake server that returns
/// [tables] and answers `process_order` and `create_loan` with [reply].
void main() {
  var tables = <String, Object>{};
  _Reply reply = _rejected();
  var requests = <http.Request>[];

  (int, Object?) answer(String name) => switch (name) {
    'process_order' || 'create_loan' => reply(),
    'get_max_weekly_payment' => (200, 100),
    _ => (200, tables[name] ?? const []),
  };

  http.Response respond(http.Request request) {
    requests.add(request);
    final (status, body) = answer(request.url.pathSegments.last);
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }

  int requestsTo(String name) =>
      requests.where((r) => r.url.pathSegments.last == name).length;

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

  const dirt = {
    'id': 1,
    'created_at': '2026-01-01T00:00:00Z',
    'name': 'Dirt',
    'minecraft_tag': 'minecraft:dirt',
    'avatar_url': '',
  };

  Map<String, Object?> listing(
    String name, {
    int owner = 8,
    int quantity = 10,
    bool isSell = true,
  }) => {
    'id': name.hashCode,
    'created_at': '2026-01-01T00:00:00Z',
    'name': name,
    'description': '',
    'price': 2.5,
    'quantity': quantity,
    'is_sell': isSell,
    'valid_market_items': dirt,
    'users': {'id': owner},
  };

  setUp(() {
    reply = _rejected();
    requests = [];
    tables = {
      'users': {'id': 7, 'money': 500},
      'economy_metrics': {
        'interest_rate': 0.05,
        'inflation': 0.01,
        'cost_multiplier': 1.5,
      },
      'inventory': [
        {
          'id': 1,
          'created_at': '2026-01-01T00:00:00Z',
          'user_id': 7,
          'quantity': 20,
          'valid_market_items': dirt,
        },
      ],
      'products': [
        listing('Their dirt'),
        listing('My dirt', owner: 7),
        listing('Gone dirt', quantity: 0),
        listing('Dirt wanted', isSell: false),
        listing('Dirt received', isSell: false, quantity: 0),
        listing('I want dirt', isSell: false, owner: 7),
      ],
    };
  });

  test('each reason for a refused order is told apart', () async {
    final replies = <(_Reply, OrderPlacementResult)>[
      (() => (200, 12), OrderPlacementResult.placed),
      (_rejected('own_listing'), OrderPlacementResult.ownListing),
      (_rejected('listing_removed'), OrderPlacementResult.listingRemoved),
      (_rejected('price_changed'), OrderPlacementResult.priceChanged),
      (_rejected('not_enough_left'), OrderPlacementResult.notEnoughLeft),
      (_rejected('not_enough_items'), OrderPlacementResult.notEnoughItems),
      (_rejected('insufficient_funds'), OrderPlacementResult.insufficientFunds),
      (_rejected('other'), OrderPlacementResult.failed),
      (_rejected(), OrderPlacementResult.failed),
      (_dropped, OrderPlacementResult.unconfirmed),
    ];
    for (final (answer, expected) in replies) {
      reply = answer;
      expect(
        await SupabaseHelper.order.placeOrder(
          productId: 3,
          quantity: 1,
          expectedPrice: 2.5,
        ),
        expected,
      );
    }
  });

  test('each reason for a refused loan is told apart', () async {
    final replies = <(_Reply, LoanCreationResult)>[
      (() => (200, 12), LoanCreationResult.created),
      (_rejected('over_limit'), LoanCreationResult.overLimit),
      (_rejected('rate_unavailable'), LoanCreationResult.rateUnavailable),
      (_rejected(), LoanCreationResult.failed),
      (_dropped, LoanCreationResult.unconfirmed),
    ];
    for (final (answer, expected) in replies) {
      reply = answer;
      expect(
        await SupabaseHelper.loan.createLoan(10, 6, false, false),
        expected,
      );
    }
  });

  Future<void> pumpApp(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1800, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: location,
      observers: [appRouteObserver],
      routes: [
        GoRoute(path: '/loan', builder: (_, __) => const CreateLoanScreen()),
        GoRoute(
          path: '/home/market',
          builder: (_, __) => const MarketScreen(),
          routes: [
            GoRoute(
              path: 'my_listings',
              builder:
                  (_, state) => MyListingsScreen(
                    initialShowSelling:
                        state.uri.queryParameters['view'] != 'buying',
                  ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  Finder errorText(String text) => find.descendant(
    of: find.byType(InlineErrorMessage),
    matching: find.textContaining(text),
  );

  bool isEnabled(WidgetTester tester, String label) =>
      tester
          .widget<ButtonStyleButton>(
            find.ancestor(
              of: find.text(label),
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          )
          .enabled;

  group('a refused purchase', () {
    Future<void> buy(WidgetTester tester) async {
      await pumpApp(tester, '/home/market');
      await tester.tap(find.text('Their dirt'));
      await tester.pumpAndSettle();
      requests = [];
      await tester.tap(find.text('Buy Item'));
      await tester.pumpAndSettle();
    }

    testWidgets('of a changed listing blocks buying and reloads', (
      tester,
    ) async {
      reply = _rejected('not_enough_left');
      await buy(tester);
      expect(errorText('no longer this many left'), findsOneWidget);
      expect(isEnabled(tester, 'Buy Item'), isFalse);
      expect(requestsTo('products'), 1);
    });

    testWidgets('for an unknown reason can be tried again', (tester) async {
      await buy(tester);
      expect(errorText('you were not charged'), findsOneWidget);
      expect(isEnabled(tester, 'Buy Item'), isTrue);
      expect(requestsTo('products'), 0);

      reply = () => (200, 12);
      await tester.tap(find.text('Buy Item'));
      await tester.pumpAndSettle();
      expect(find.byType(InlineErrorMessage), findsNothing);
      expect(find.text('Buy Item'), findsNothing);
    });

    testWidgets('for too little money shows the new balance', (tester) async {
      reply = () {
        tables['users'] = {'id': 7, 'money': 5};
        return _rejected('insufficient_funds')();
      };
      await buy(tester);
      expect(errorText('enough money'), findsOneWidget);
      expect(find.textContaining('buy up to 2 of 10'), findsOneWidget);
    });

    testWidgets('with a lost reply does not say nothing was charged', (
      tester,
    ) async {
      reply = _dropped;
      await buy(tester);
      expect(errorText('could not confirm the purchase'), findsOneWidget);
      expect(find.textContaining('not charged'), findsNothing);
      expect(isEnabled(tester, 'Buy Item'), isFalse);
    });
  });

  testWidgets('a refused sale says why in the window', (tester) async {
    reply = _rejected('insufficient_funds');
    await pumpApp(tester, '/home/market');
    await tester.tap(find.text('Sell Items'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dirt wanted'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sell Item'));
    await tester.pumpAndSettle();
    expect(errorText('buyer can\'t afford'), findsOneWidget);
    expect(isEnabled(tester, 'Sell Item'), isTrue);
  });

  testWidgets('own and sold-out listings are marked', (tester) async {
    await pumpApp(tester, '/home/market');
    expect(find.text('Your listing'), findsOneWidget);
    expect(find.text('Sold out'), findsOneWidget);

    await tester.tap(find.text('Sell Items'));
    await tester.pumpAndSettle();
    expect(find.text('Your listing'), findsOneWidget);
    expect(find.text('Fulfilled'), findsOneWidget);
    // Only on the listing the player can sell to
    expect(find.textContaining('Can fulfill'), findsOneWidget);

    await tester.tap(find.text('I want dirt'));
    await tester.pumpAndSettle();
    expect(find.byType(MyListingsScreen), findsOneWidget);
    expect(find.text('I want dirt'), findsOneWidget);
    expect(find.text('My dirt'), findsNothing);
  });

  testWidgets('a player that could not be loaded owns no listings', (
    tester,
  ) async {
    tables['users'] = const [];
    tables['products'] = [
      {...listing('Ownerless dirt'), 'users': null},
    ];
    await pumpApp(tester, '/home/market');
    expect(find.text('Your listing'), findsNothing);
  });

  group('a refused loan', () {
    Future<void> create(WidgetTester tester) async {
      await pumpApp(tester, '/loan');
      requests = [];
      await tester.tap(find.text('Create Loan'));
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .descendant(
              of: find.byType(Dialog),
              matching: find.bySubtype<ElevatedButton>(),
            )
            .last,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('over the limit loads the new limit', (tester) async {
      reply = _rejected('over_limit');
      await create(tester);
      expect(errorText('over your borrowing limit'), findsOneWidget);
      expect(requestsTo('get_max_weekly_payment'), 1);
    });

    testWidgets('with a lost reply warns about a second loan', (tester) async {
      reply = _dropped;
      await create(tester);
      expect(errorText('Check your loans'), findsOneWidget);
      expect(isEnabled(tester, 'Create Loan'), isTrue);
    });
  });
}
