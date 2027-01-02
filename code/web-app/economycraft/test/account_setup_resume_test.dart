// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/account_setup_resume_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/classes/account_setup_progress.dart';
import 'package:economycraft/classes/account_setup_status.dart';
import 'package:economycraft/screens/login/account_setup_screen.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_colony_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_finalizing_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_loan_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_profile_page.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_resume_card.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_welcome_page.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' show window;

/// Opens account setup against a fake server that keeps what is written to it.
///
/// Requests whose "METHOD table" is in [failing] fail.
void main() {
  const createdAt = '2026-01-01T00:00:00Z';
  const colony = {
    'id': 3,
    'name': 'Oakton',
    'user_id': 7,
    'created_at': createdAt,
  };
  const loan = {'id': 5, 'starting_principal': 1000, 'created_at': createdAt};
  const marketItem = {
    'id': 2,
    'name': 'Town Hall',
    'minecraft_tag': 'minecolonies:blockhuttownhall',
    'avatar_url': '',
    'created_at': createdAt,
  };
  Map<String, Object?> inventoryRow(int quantity) => {
    'id': 1,
    'created_at': createdAt,
    'user_id': 7,
    'market_item_id': 2,
    'quantity': quantity,
    'valid_market_items': marketItem,
  };

  var failing = <String>{};
  var tables = <String, List<Map<String, Object?>>>{};
  var requests = <String>[];
  Object? addedItems;

  http.Response respond(http.Request request) {
    final table = request.url.pathSegments.last;
    final call = '${request.method} $table';
    requests.add(call);

    http.Response json(Object? body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
      request: request,
    );

    if (failing.contains(call)) return json({'message': 'Server error'}, 500);
    if (table == 'create_loan') return json(5);
    if (table == 'add_inventory_items') {
      addedItems = (jsonDecode(request.body) as Map)['p_items'];
      return json(2);
    }

    final rows = tables.putIfAbsent(table, () => []);
    var result = rows;
    if (request.method == 'POST') {
      final body = jsonDecode(request.body);
      result = [
        for (final row in body is List ? body : [body])
          {'id': 9, 'created_at': createdAt, ...row as Map<String, dynamic>},
      ];
      rows.addAll(result);
    } else if (request.method == 'PATCH') {
      final changes = jsonDecode(request.body) as Map<String, dynamic>;
      for (final row in rows) {
        row.addAll(changes);
      }
    }

    final wantsObject =
        request.headers['Accept']?.contains('pgrst.object') ?? false;
    if (!wantsObject) return json(result);
    if (result.isNotEmpty) return json(result.first);
    return json({
      'code': 'PGRST116',
      'message': 'Not a single row',
      'details': 'The result contains 0 rows',
    }, 406);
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
          'created_at': createdAt,
        },
      }),
    );
  });

  setUp(() {
    window.localStorage.clear();
    failing = {};
    requests = [];
    addedItems = null;
    tables = {
      'users': [
        {
          'id': 7,
          'minecraft_username': null,
          'linked_colony': null,
          'account_setup_complete': false,
        },
      ],
    };
  });

  void setPlayer(Map<String, Object?> values) =>
      tables['users']!.first.addAll(values);

  void setColonyDone() {
    setPlayer({'minecraft_username': 'Steve', 'linked_colony': 3});
    tables['companies'] = [
      {...colony},
    ];
  }

  void saveProgress(int pageIndex, {String? loanKey}) {
    SupabaseHelper.login.cacheAccountSetupProgress(
      AccountSetupProgress(pageIndex: pageIndex, selectedLoanKey: loanKey),
    );
  }

  bool hasSavedProgress() =>
      SupabaseHelper.login.getCachedAccountSetupProgress() != null;

  /// Spinners never settle, so this pumps for a fixed time instead.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openSetup(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/setup',
      routes: [
        GoRoute(path: '/setup', builder: (_, __) => const AccountSetupScreen()),
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: Text('Home')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await settle(tester);
  }

  testWidgets('a new player starts at the welcome page', (tester) async {
    await openSetup(tester);
    expect(find.byType(SetupWelcomePage), findsOneWidget);
  });

  testWidgets('saved progress can not skip an unlinked username', (
    tester,
  ) async {
    saveProgress(AccountSetupPage.loan);
    await openSetup(tester);
    expect(find.byType(SetupProfilePage), findsOneWidget);
  });

  testWidgets('a linked username is not asked for again', (tester) async {
    setPlayer({'minecraft_username': 'Steve'});
    await openSetup(tester);
    expect(find.byType(SetupColonyPage), findsOneWidget);
  });

  testWidgets('an owned colony is linked instead of created again', (
    tester,
  ) async {
    setColonyDone();
    setPlayer({'linked_colony': null});
    await openSetup(tester);

    expect(find.byType(SetupLoanPage), findsOneWidget);
    expect(tables['users']!.first['linked_colony'], 3);
    expect(requests, isNot(contains('POST companies')));
  });

  testWidgets('a colony whose creation looked failed is reused', (
    tester,
  ) async {
    setPlayer({'minecraft_username': 'Steve'});
    await openSetup(tester);

    tables['companies'] = [
      {...colony},
    ];
    await tester.enterText(find.byType(TextField), 'Oakton');
    await tester.pump();
    await tester.tap(find.text('Create Colony').last);
    await settle(tester);

    expect(find.byType(SetupLoanPage), findsOneWidget);
    expect(requests, isNot(contains('POST companies')));
  });

  testWidgets('a taken loan still gets its missing items', (tester) async {
    setColonyDone();
    tables['loans'] = [
      {...loan},
    ];
    tables['inventory'] = [inventoryRow(0)];
    await openSetup(tester);

    expect(find.text('Home'), findsOneWidget);
    // The basic loan's two huts, found by tag and not by a hardcoded id
    expect(addedItems, [
      {'minecraft_tag': 'minecolonies:blockhuttownhall', 'quantity': 1},
      {'minecraft_tag': 'minecolonies:blockhuttavern', 'quantity': 1},
    ]);
    expect(tables['users']!.first['account_setup_complete'], true);
  });

  testWidgets('items the player already has are not added again', (
    tester,
  ) async {
    setColonyDone();
    tables['loans'] = [
      {...loan},
    ];
    tables['inventory'] = [inventoryRow(1)];
    await openSetup(tester);

    expect(find.text('Home'), findsOneWidget);
    expect(addedItems, isNull);
  });

  testWidgets('a saved "no loan" choice is kept', (tester) async {
    setColonyDone();
    saveProgress(AccountSetupPage.finalizing, loanKey: 'none');
    await openSetup(tester);

    expect(find.text('Home'), findsOneWidget);
    expect(requests, isNot(contains('POST create_loan')));
    expect(addedItems, isNull);
  });

  testWidgets('setup is not finished if the items could not be added', (
    tester,
  ) async {
    setColonyDone();
    saveProgress(AccountSetupPage.finalizing, loanKey: 'basic');
    failing = {'POST add_inventory_items'};
    await openSetup(tester);

    expect(find.text('Try Again'), findsOneWidget);
    expect(tables['users']!.first['account_setup_complete'], false);
  });

  testWidgets('a failed last save keeps the progress and can be retried', (
    tester,
  ) async {
    setColonyDone();
    saveProgress(AccountSetupPage.finalizing, loanKey: 'basic');
    failing = {'PATCH users'};
    await openSetup(tester);

    expect(find.byType(SetupFinalizingPage), findsOneWidget);
    expect(hasSavedProgress(), isTrue);

    failing = {};
    // The first try added the items
    tables['inventory'] = [inventoryRow(1)];
    await tester.tap(find.text('Try Again'));
    await settle(tester);

    expect(find.text('Home'), findsOneWidget);
    expect(hasSavedProgress(), isFalse);
    expect(
      requests.where((call) => call == 'POST add_inventory_items'),
      hasLength(1),
    );
  });

  testWidgets('a player who finished setup goes home', (tester) async {
    setColonyDone();
    setPlayer({'account_setup_complete': true});
    await openSetup(tester);
    expect(find.text('Home'), findsOneWidget);
  });

  for (final table in ['users', 'companies', 'loans']) {
    testWidgets('a failed $table check is not taken as "not done"', (
      tester,
    ) async {
      setColonyDone();
      failing = {'GET $table'};
      await openSetup(tester);
      expect(find.byType(SetupResumeCard), findsOneWidget);

      failing = {};
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.byType(SetupLoanPage), findsOneWidget);
    });
  }

  test('the last save fails if no player was updated', () async {
    tables['users'] = [];
    expect(await SupabaseHelper.login.setSignupComplete(true), isFalse);
    expect(window.localStorage.getItem('signup_complete_user'), isNull);
  });
}
