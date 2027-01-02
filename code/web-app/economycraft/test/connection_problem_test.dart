// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/connection_problem_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/app_version.dart';
import 'package:economycraft/main.dart';
import 'package:economycraft/screens/connection_problem_screen.dart';
import 'package:economycraft/screens/home/home_screen.dart';
import 'package:economycraft/screens/login/account_setup_screen.dart';
import 'package:economycraft/screens/market/market_screen.dart';
import 'package:economycraft/screens/out_of_date_screen.dart';
import 'package:economycraft/screens/startup_error_app.dart';
import 'package:economycraft/services/app_version_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' as web;

/// Where the router sends a signed-in player when the version or setup check
/// fails.
void main() {
  var failingTables = <String>{};
  var version = appVersion;
  var isSetupComplete = true;
  var requestedTables = <String>[];

  http.Response respond(http.Request request) {
    final table = request.url.pathSegments.last;
    requestedTables.add(table);
    final isFailing = failingTables.contains(table);
    final Object body = switch (table) {
      _ when isFailing => {'message': 'Server error'},
      'users' => {
        'id': 7,
        'money': 500,
        'account_setup_complete': isSetupComplete,
      },
      'app_version' => {'version': version},
      _ => const [],
    };
    return http.Response(
      jsonEncode(body),
      isFailing ? 500 : 200,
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
    failingTables = {};
    version = appVersion;
    isSetupComplete = true;
    requestedTables = [];
    AppVersionCheck.reset();
    web.window.localStorage.clear();
  });

  /// Loading animations never settle, so this pumps for a fixed time instead.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  GoRouter router(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first));

  Future<void> go(WidgetTester tester, String location) async {
    router(tester).go(location);
    await settle(tester);
  }

  /// The app's router is shared, so this first leaves the page the previous
  /// test ended on, and then forgets what the checks answered on the way.
  Future<void> openApp(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(2400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The test font is about twice as wide as the app's.
    tester.platformDispatcher.textScaleFactorTestValue = 0.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final (failing, serverVersion, isComplete) = (
      failingTables,
      version,
      isSetupComplete,
    );
    failingTables = {};
    version = appVersion;
    isSetupComplete = true;
    await tester.pumpWidget(const MyApp());
    await settle(tester);
    await go(tester, '/home/server_info');

    failingTables = failing;
    version = serverVersion;
    isSetupComplete = isComplete;
    requestedTables = [];
    AppVersionCheck.reset();
    web.window.localStorage.clear();
    await go(tester, location);
  }

  Future<void> tryAgain(WidgetTester tester) async {
    await tester.tap(find.text('Try again'));
    await settle(tester);
  }

  group('the version check', () {
    testWidgets('lets the player in when it fails', (tester) async {
      failingTables = {'app_version'};
      await openApp(tester, '/home');
      expect(requestedTables, contains('app_version'));
      expect(find.byType(MyHomePage), findsOneWidget);
    });

    testWidgets('stops an old version every time', (tester) async {
      version = 'newer';
      await openApp(tester, '/home');
      expect(find.byType(OutOfDateScreen), findsOneWidget);
      expect(find.text('Reload'), findsOneWidget);

      await go(tester, '/home/market');
      expect(find.byType(OutOfDateScreen), findsOneWidget);
    });

    testWidgets('runs once for several page changes', (tester) async {
      await openApp(tester, '/home');
      await go(tester, '/home/market');
      await go(tester, '/home/orders');
      expect(requestedTables.where((t) => t == 'app_version'), hasLength(1));
    });
  });

  group('a failed setup check', () {
    testWidgets('can be retried until the player gets where they were going', (
      tester,
    ) async {
      failingTables = {'users'};
      await openApp(tester, '/home/market?view=buying');
      expect(find.byType(ConnectionProblemScreen), findsOneWidget);
      expect(find.byType(AccountSetupScreen), findsNothing);

      await tryAgain(tester);
      expect(find.byType(ConnectionProblemScreen), findsOneWidget);
      expect(find.textContaining('Still no connection'), findsOneWidget);

      failingTables = {};
      await tryAgain(tester);
      expect(find.byType(MarketScreen), findsOneWidget);
      expect(
        router(tester).routerDelegate.currentConfiguration.uri.toString(),
        '/home/market?view=buying',
      );
    });

    testWidgets('leads to setup if the player turns out not to be done', (
      tester,
    ) async {
      failingTables = {'users'};
      isSetupComplete = false;
      await openApp(tester, '/home');
      expect(find.byType(ConnectionProblemScreen), findsOneWidget);

      failingTables = {};
      await tryAgain(tester);
      expect(find.byType(AccountSetupScreen), findsOneWidget);
    });

    testWidgets('leaves a player on the setup page there', (tester) async {
      failingTables = {'users'};
      await openApp(tester, '/login/signup/account_setup');
      expect(find.byType(AccountSetupScreen), findsOneWidget);
    });
  });

  testWidgets('the connection problem page never returns to itself', (
    tester,
  ) async {
    await openApp(tester, '/connection_problem?from=/connection_problem');
    expect(find.byType(MyHomePage), findsOneWidget);
  });

  testWidgets('the startup error page offers a reload', (tester) async {
    await tester.pumpWidget(const StartupErrorApp());
    expect(find.text('Could not start'), findsOneWidget);
    expect(find.text('Reload'), findsOneWidget);
  });
}
