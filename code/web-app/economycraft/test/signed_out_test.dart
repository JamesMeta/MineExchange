// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/signed_out_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'package:economycraft/main.dart';
import 'package:economycraft/screens/login/login_screen.dart';
import 'package:economycraft/screens/login/signup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Where the router sends someone who isn't signed in.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://localhost',
      anonKey: 'test',
      httpClient: MockClient((_) async => http.Response('[]', 200)),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
  });

  /// Animations may never settle, so this pumps for a fixed time instead.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Opens the app, and then [location] if one is given.
  Future<void> openApp(WidgetTester tester, [String? location]) async {
    tester.view.physicalSize = const Size(2400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The test font is about twice as wide as the app's.
    tester.platformDispatcher.textScaleFactorTestValue = 0.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const MyApp());
    await settle(tester);
    if (location == null) return;

    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await settle(tester);
  }

  testWidgets('the app opens on the login page', (tester) async {
    await openApp(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  for (final location in ['/home', '/home/market', '/connection_problem']) {
    testWidgets('$location leads to the login page', (tester) async {
      // Starts on another page, so staying there would fail the test.
      await openApp(tester, '/login/signup');
      expect(find.byType(SignupScreen), findsOneWidget);

      await openApp(tester, location);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(SignupScreen), findsNothing);
    });
  }

  testWidgets('account setup leads to the signup page', (tester) async {
    await openApp(tester, '/login');
    await openApp(tester, '/login/signup/account_setup');
    expect(find.byType(SignupScreen), findsOneWidget);
  });
}
