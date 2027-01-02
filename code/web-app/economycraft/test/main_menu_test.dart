// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/main_menu_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/app_version.dart';
import 'package:economycraft/classes/menu_counters.dart';
import 'package:economycraft/common_widgets/main_menu.dart';
import 'package:economycraft/main.dart';
import 'package:economycraft/screens/colony_management/colony_management_screen.dart';
import 'package:economycraft/screens/home/home_screen.dart';
import 'package:economycraft/screens/market/market_screen.dart';
import 'package:economycraft/screens/order/order_selection_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The menu around the real app's screens, for a player who has no orders,
/// loans or colony.
void main() {
  /// Every `/home` route and the menu destination it belongs to.
  const destinations = {
    '/home': 'Dashboard',
    '/home/market': 'Market',
    '/home/market/my_listings': 'Market',
    '/home/orders': 'Orders',
    '/home/inventory': 'Inventory',
    '/home/colony': 'My Colony',
    '/home/loans': 'Illager Loans',
    '/home/loans/view/12': 'Illager Loans',
    '/home/loans/create': 'Illager Loans',
    '/home/player_overview': 'Players',
    '/home/profile': 'Profile',
    '/home/server_info': 'Server Info',
  };

  var requests = <http.Request>[];

  /// What the server counts for each table. Counting fails without a number.
  var counts = <String, int>{};

  http.Response respond(http.Request request) {
    requests.add(request);
    if (request.method == 'HEAD') {
      final count = counts[request.url.pathSegments.last];
      return http.Response(
        '',
        count == null ? 500 : 200,
        headers: {if (count != null) 'content-range': '*/$count'},
        request: request,
      );
    }
    final Object body = switch (request.url.pathSegments.last) {
      'users' => {'id': 7, 'money': 500, 'account_setup_complete': true},
      'app_version' => {'version': appVersion},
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

  setUp(() {
    menuExpandedChoice.value = null;
    menuCounters.clear();
    counts = {'orders': 0, 'loans': 0};
  });

  /// Loading animations never settle, so this pumps for a fixed time instead.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Goes to [location] like a link on the current screen would.
  Future<void> go(WidgetTester tester, String location) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await settle(tester);
  }

  void setWidth(WidgetTester tester, double width) {
    tester.view.physicalSize = Size(width, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The test font is about twice as wide as the app's.
    tester.platformDispatcher.textScaleFactorTestValue = 0.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// The app's router is shared, so each test starts by going to [location].
  Future<void> openApp(
    WidgetTester tester, {
    required double width,
    String location = '/home',
  }) async {
    setWidth(tester, width);
    await tester.pumpWidget(const MyApp());
    await settle(tester);
    await go(tester, location);
    requests = [];
  }

  Finder menuItem(String title) =>
      find.descendant(of: find.byType(MainMenu), matching: find.text(title));

  Future<void> choose(WidgetTester tester, String title) async {
    await tester.tap(menuItem(title));
    await settle(tester);
  }

  List<String?> highlighted(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: find.byType(ListView), matching: find.byType(Text)),
    ))
      if (destinations.containsValue(text.data) &&
          text.style?.fontWeight == FontWeight.bold)
        text.data,
  ];

  group('a wide window', () {
    testWidgets('shows the menu on every screen', (tester) async {
      await openApp(tester, width: 2400);
      menuExpandedChoice.value = true;
      for (final MapEntry(key: location, value: title)
          in destinations.entries) {
        await go(tester, location);
        expect(find.byType(MainMenu), findsOneWidget, reason: location);
        expect(highlighted(tester), [title], reason: location);
        expect(find.byTooltip('Open menu'), findsNothing, reason: location);
      }
    });

    testWidgets('moves between screens without reloading the dashboard', (
      tester,
    ) async {
      await openApp(tester, width: 2400, location: '/home/market');
      await choose(tester, 'Orders');
      expect(find.byType(OrderSelectionScreen), findsOneWidget);
      expect(find.byType(MarketScreen, skipOffstage: false), findsNothing);
      // Only the dashboard loads the player's loans. The menu counts them.
      bool isForLoans(http.Request request) =>
          request.method == 'GET' && request.url.path.endsWith('/loans');
      expect(requests.where(isForLoans), isEmpty);

      await choose(tester, 'Dashboard');
      expect(find.byType(MyHomePage), findsOneWidget);
      expect(requests.where(isForLoans), isNotEmpty);
    });

    testWidgets('stays collapsed when changing screens', (tester) async {
      await openApp(tester, width: 2400);
      await tester.tap(find.byTooltip('Collapse menu'));
      await settle(tester);
      expect(menuItem('Market'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(MainMenu),
          matching: find.byIcon(Icons.storefront),
        ),
      );
      await settle(tester);
      expect(find.byType(MarketScreen), findsOneWidget);
      expect(menuItem('Market'), findsNothing);

      await tester.tap(find.byTooltip('Expand menu'));
      await settle(tester);
      await choose(tester, 'Dashboard');
      expect(menuItem('Market'), findsOneWidget);
    });

    testWidgets('starts collapsed when there is less room', (tester) async {
      await openApp(tester, width: 1100);
      expect(menuItem('Market'), findsNothing);
      setWidth(tester, 1300);
      await settle(tester);
      expect(menuItem('Market'), findsOneWidget);
    });

    testWidgets('stays open on the colony screen', (tester) async {
      await openApp(tester, width: 1300);
      await choose(tester, 'My Colony');
      expect(find.byType(ColonyManagementScreen), findsOneWidget);
      expect(menuItem('Market'), findsOneWidget);
    });
  });

  group('counters', () {
    Finder counter(String label) => find.descendant(
      of: find.byType(MainMenu),
      matching: find.descendant(
        of: find.byType(Badge),
        matching: find.text(label),
      ),
    );

    testWidgets('count only what needs the player\'s attention', (
      tester,
    ) async {
      counts = {'orders': 3, 'loans': 1};
      await openApp(tester, width: 2400);
      await choose(tester, 'Market');
      expect(counter('3'), findsOneWidget);
      expect(counter('1'), findsOneWidget);
      expect(find.byTooltip('3 orders to deliver'), findsOneWidget);
      expect(find.byTooltip('1 loan with missed payments'), findsOneWidget);

      Map<String, String> filters(String table) =>
          requests
              .lastWhere(
                (request) =>
                    request.method == 'HEAD' &&
                    request.url.path.endsWith('/$table'),
              )
              .url
              .queryParameters;
      expect(filters('orders'), {'seller_id': 'eq.7', 'complete': 'eq.false'});
      expect(filters('loans'), {
        'user_id': 'eq.7',
        'principal': 'gt.0',
        'missed_payments': 'gt.0',
      });
    });

    testWidgets('are hidden at 0 and when they fail to load', (tester) async {
      await openApp(tester, width: 2400);
      expect(counter('0'), findsNothing);

      counts = {'orders': 2};
      await choose(tester, 'Market');
      expect(counter('2'), findsOneWidget);
      expect(find.byTooltip('2 orders to deliver'), findsOneWidget);
      expect(menuCounters.loansBehind, isNull);

      counts = {};
      await choose(tester, 'Dashboard');
      expect(counter('2'), findsNothing);
    });

    testWidgets('stay visible when the menu is collapsed', (tester) async {
      counts = {'orders': 3, 'loans': 0};
      await openApp(tester, width: 1100);
      expect(counter('3'), findsOneWidget);
      expect(find.byTooltip('Orders: 3 orders to deliver'), findsOneWidget);
    });

    testWidgets('are up to date after going back', (tester) async {
      counts = {'orders': 3, 'loans': 0};
      await openApp(tester, width: 2400);
      await choose(tester, 'Orders');
      counts = {'orders': 2, 'loans': 0};
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byType(MyHomePage), findsOneWidget);
      expect(counter('2'), findsOneWidget);
    });
  });

  group('dialogs', () {
    Future<void> openHelp(WidgetTester tester) async {
      await tester.tap(find.text('How it works'));
      await settle(tester);
      expect(find.byType(Dialog), findsOneWidget);
    }

    testWidgets('close without closing the screen behind them', (tester) async {
      await openApp(tester, width: 2400, location: '/home/orders');
      await openHelp(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byWidgetPredicate(
            (widget) => widget is ButtonStyleButton,
          ),
        ),
      );
      await settle(tester);
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(OrderSelectionScreen), findsOneWidget);
    });

    testWidgets('close with their screen', (tester) async {
      await openApp(tester, width: 2400, location: '/home/orders');
      await openHelp(tester);
      await go(tester, '/home/market');
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(MarketScreen), findsOneWidget);
    });
  });

  group('a narrow window', () {
    testWidgets('has a menu button on every screen', (tester) async {
      await openApp(tester, width: 890);
      for (final MapEntry(key: location, value: title)
          in destinations.entries) {
        await go(tester, location);
        expect(find.byType(MainMenu), findsNothing, reason: location);
        await tester.tap(find.byTooltip('Open menu'));
        await settle(tester);
        expect(highlighted(tester), [title], reason: location);
      }
    });

    testWidgets('closes the menu after choosing a page', (tester) async {
      await openApp(tester, width: 890);
      await tester.tap(find.byTooltip('Open menu'));
      await settle(tester);
      await choose(tester, 'Market');
      expect(find.byType(MarketScreen), findsOneWidget);
      expect(find.byType(MainMenu), findsNothing);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byType(MyHomePage), findsOneWidget);
      expect(find.byType(MainMenu), findsNothing);
    });

    testWidgets('keeps the screen\'s state when the window is resized', (
      tester,
    ) async {
      await openApp(tester, width: 2400, location: '/home/market');
      await tester.enterText(find.byType(TextField).first, 'dirt');
      setWidth(tester, 890);
      await settle(tester);
      expect(find.byTooltip('Open menu'), findsOneWidget);
      expect(find.text('dirt'), findsOneWidget);
    });
  });
}
