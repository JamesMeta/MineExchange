// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/service_failure_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/screens/market/widgets/sell_product_dialog_widget.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Runs the service modules against a fake server, where requests to the
/// tables in [failingTables] fail and the rest find no rows. Only `users`
/// has a row: the signed-in player's.
void main() {
  var failingTables = <String>{};

  http.Response respond(http.Request request) {
    final table = request.url.pathSegments.last;
    final isFailing = failingTables.contains(table);
    final Object body =
        isFailing
            ? {'message': 'Server error'}
            : table == 'users'
            ? {'id': 7, 'money': 0}
            : const [];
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

  setUp(() => failingTables = {});

  final playerQueries = <String, Future<Object?> Function()>{
    'orders': SupabaseHelper.order.getOrdersUserIsBuyer,
    'networth_history': SupabaseHelper.home.getNetworthvsTime,
    'inventory': SupabaseHelper.inventory.getUserInventory,
    'loans': SupabaseHelper.loan.getUsersLoans,
  };

  for (final MapEntry(key: table, value: load) in playerQueries.entries) {
    test('$table: empty, failed and unknown player differ', () async {
      expect(await load(), isEmpty);

      failingTables = {table};
      expect(await load(), isNull);

      // The query itself works, but there is no player id to run it with.
      failingTables = {'users'};
      expect(await load(), isNull);
    });
  }

  test('sales, listings and balance are null when they fail', () async {
    expect(await SupabaseHelper.order.getOrdersUserIsSeller(), isEmpty);
    expect(await SupabaseHelper.product.getAllProducts(), isEmpty);
    expect(await SupabaseHelper.player.getUserBalance(), 0);

    failingTables = {'orders', 'products', 'users'};
    expect(await SupabaseHelper.order.getOrdersUserIsSeller(), isNull);
    expect(await SupabaseHelper.product.getAllProducts(), isNull);
    expect(await SupabaseHelper.player.getUserBalance(), isNull);
  });

  test('owning no colony is not a failure', () async {
    expect(await SupabaseHelper.company.getUsersColony(), (colony: null));

    failingTables = {'companies'};
    expect(await SupabaseHelper.company.getUsersColony(), isNull);

    failingTables = {'users'};
    expect(await SupabaseHelper.company.getUsersColony(), isNull);
  });

  testWidgets('a failed balance is not shown as too little money', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SellProductDialogWidget(
            product: Product.fromMap({
              'id': 1,
              'name': 'Oak Log',
              'price': 5,
              'quantity': 10,
              'is_sell': true,
              'created_at': '2026-01-01T00:00:00Z',
            }),
            userBalance: null,
            userBalanceFuture: Future.value(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.textContaining('Could not load your balance'), findsWidgets);
    expect(find.textContaining('Insufficient funds'), findsNothing);
    expect(find.textContaining('too low'), findsNothing);
  });
}
