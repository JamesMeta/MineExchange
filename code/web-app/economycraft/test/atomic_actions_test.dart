// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/atomic_actions_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/classes/ad_campaign_order.dart';
import 'package:economycraft/classes/ad_campaign_tier.dart';
import 'package:economycraft/classes/blockhut.dart';
import 'package:economycraft/classes/hut_purchase_result.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/order_delivery_result.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/screens/colony_management/widgets/buildings/colony_buildings_section.dart';
import 'package:economycraft/screens/colony_management/widgets/marketing/colony_marketing_section.dart';
import 'package:economycraft/screens/order/order_selection_screen.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Answers a database function call, or throws to drop the connection.
typedef _Reply = (int, Object?) Function();

/// What the database sends when a function raises an exception.
_Reply _rejected({String? hint, String code = 'P0001'}) =>
    () => (400, {'code': code, 'message': 'Rejected', 'hint': hint});

(int, Object?) _succeeded() => (204, null);

(int, Object?) _dropped() => throw http.ClientException('Connection lost');

/// Delivering an order, buying a hut and launching a campaign, against a fake
/// server that returns [tables] and answers function calls with [reply].
void main() {
  const functions = {'deliver_order', 'buy_hut', 'launch_ad_campaign'};
  var tables = <String, Object>{};
  _Reply reply = _succeeded;
  var requests = <http.Request>[];

  http.Response respond(http.Request request) {
    requests.add(request);
    final name = request.url.pathSegments.last;
    final (status, body) =
        functions.contains(name) ? reply() : (200, tables[name] ?? const []);
    return http.Response(
      status == 204 ? '' : jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }

  /// Every request that could have changed something.
  List<http.Request> changes() =>
      requests
          .where((request) => !const {'GET', 'HEAD'}.contains(request.method))
          .toList();

  /// Checks that one call to [function] was the only change asked for.
  void expectOnlyCall(String function, Map<String, Object?> params) {
    expect(changes().single.url.path, endsWith('/rpc/$function'));
    expect(jsonDecode(changes().single.body), params);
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

  const dirt = {
    'id': 1,
    'created_at': '2026-01-01T00:00:00Z',
    'name': 'Dirt',
    'minecraft_tag': 'minecraft:dirt',
    'avatar_url': '',
    'ai_buys': true,
  };
  const townhall = {
    'id': 2,
    'name': 'Townhall',
    'minecraft_tag': 'minecolonies:blockhuttownhall',
    'avatar_url': '',
    'hut_price': 100,
    'hut_relevance': 5,
  };

  setUp(() {
    reply = _succeeded;
    requests = [];
    final createdAt = DateTime.now().toUtc().toIso8601String();
    tables = {
      'users': {'id': 7, 'money': 500, 'automatic_order_fulfillment': true},
      'valid_market_items': [townhall],
      'economy_metrics': [
        {'interest_rate': 0.05, 'inflation': 0.01, 'cost_multiplier': 1.5},
      ],
      'inventory': [
        {
          'id': 1,
          'created_at': createdAt,
          'user_id': 7,
          'quantity': 5,
          'market_item_id': 1,
          'valid_market_items': dirt,
        },
      ],
      'orders': [
        {
          'id': 12,
          'product_id': 3,
          'user_id': 8,
          'seller_id': 7,
          'quantity': 5,
          'payment': 10,
          'created_at': createdAt,
          'order_timeout':
              DateTime.now().add(const Duration(days: 7)).toIso8601String(),
          'complete': false,
          'received': false,
          'item': dirt,
          // The seller removed the listing after it was ordered from
          'product': null,
        },
      ],
    };
  });

  final hut = Blockhut.fromMap(townhall).withCostMultiplier(1.5);
  final campaign = AdCampaignOrder(
    tier: AdCampaignTier.medium,
    startDate: DateTime(2027, 1, 4),
    endDate: DateTime(2027, 1, 6),
    population: 7,
    costMultiplier: 1.5,
  );

  /// Checks what [run] resolves to for each way the database can answer.
  void testResults<T>(
    String name,
    Future<T> Function() run, {
    required T success,
    required T failed,
    required T unconfirmed,
    required Map<String, T> reasons,
  }) {
    test('$name results', () async {
      final replies = <(String, _Reply, T)>[
        ('success', _succeeded, success),
        for (final MapEntry(key: hint, value: result) in reasons.entries)
          (hint, _rejected(hint: hint), result),
        ('no reason', _rejected(), failed),
        ('unknown reason', _rejected(hint: 'other'), failed),
        ('missing function', _rejected(code: 'PGRST202'), failed),
        // These can arrive after the change was made
        ('dropped connection', _dropped, unconfirmed),
        ('gateway error', () => (502, 'Bad gateway'), unconfirmed),
        ('lost database', _rejected(code: '08006'), unconfirmed),
        ('database shutdown', _rejected(code: '57P01'), unconfirmed),
        ('PostgREST lost it', _rejected(code: 'PGRST001'), unconfirmed),
      ];
      for (final (description, answer, expected) in replies) {
        reply = answer;
        expect(await run(), expected, reason: description);
      }
    });
  }

  testResults(
    'delivery',
    () => SupabaseHelper.order.deliverOrder(12),
    success: OrderDeliveryResult.delivered,
    failed: OrderDeliveryResult.failed,
    unconfirmed: OrderDeliveryResult.unconfirmed,
    reasons: {
      'not_enough_items': OrderDeliveryResult.notEnoughItems,
      'order_closed': OrderDeliveryResult.orderClosed,
    },
  );

  testResults(
    'hut purchase',
    () => SupabaseHelper.inventory.buyHut(hut: hut, quantity: 2),
    success: HutPurchaseResult.purchased,
    failed: HutPurchaseResult.failed,
    unconfirmed: HutPurchaseResult.unconfirmed,
    reasons: {
      'insufficient_funds': HutPurchaseResult.insufficientFunds,
      'price_changed': HutPurchaseResult.priceChanged,
    },
  );

  testResults(
    'campaign',
    () => SupabaseHelper.company.launchAdCampaign(colonyId: 4, order: campaign),
    success: CampaignLaunchResult.launched,
    failed: CampaignLaunchResult.failed,
    unconfirmed: CampaignLaunchResult.unconfirmed,
    reasons: {
      'insufficient_funds': CampaignLaunchResult.insufficientFunds,
      'price_changed': CampaignLaunchResult.priceChanged,
      'too_many_campaigns': CampaignLaunchResult.tooManyOverlapping,
    },
  );

  test('a campaign is sent with its dates and price', () async {
    await SupabaseHelper.company.launchAdCampaign(colonyId: 4, order: campaign);
    expectOnlyCall('launch_ad_campaign', {
      'p_company_id': 4,
      'p_tier': 'medium',
      'p_starts_at': DateTime(2027, 1, 4).toUtc().toIso8601String(),
      'p_ends_at': DateTime(2027, 1, 6).toUtc().toIso8601String(),
      // 75 a day x 1.5 inflation x 1.2 for 7 citizens x 2 days
      'p_expected_cost': closeTo(270, 0.001),
    });
  });

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pumpAndSettle();
  }

  group('delivering', () {
    Future<void> deliver(WidgetTester tester) async {
      await pump(
        tester,
        const OrderSelectionScreen(initialRole: OrderRole.seller),
      );
      await tester.tap(find.text('Deliver'));
      // The card shows an endless spinner behind the confirmation
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Deliver').last);
      await tester.pumpAndSettle();
    }

    testWidgets('is one call', (tester) async {
      await deliver(tester);
      expectOnlyCall('deliver_order', {'p_order_id': 12});
      expect(find.text('Order #12 delivered.'), findsOneWidget);
      // The menu counts the orders left to deliver again.
      bool isCount(http.Request request) =>
          request.method == 'HEAD' && request.url.path.endsWith('/orders');
      expect(
        requests.indexWhere(isCount),
        greaterThan(requests.indexOf(changes().single)),
      );
    });

    testWidgets('says nothing was delivered when refused', (tester) async {
      reply = _rejected();
      await deliver(tester);
      expect(find.textContaining('Nothing was delivered'), findsOneWidget);
    });

    testWidgets('does not claim that after a lost reply', (tester) async {
      reply = _dropped;
      await deliver(tester);
      expect(
        find.textContaining('could not confirm the delivery'),
        findsOneWidget,
      );
      expect(find.textContaining('Nothing was delivered'), findsNothing);
    });
  });

  group('buying a hut', () {
    Future<void> buy(WidgetTester tester) async {
      await pump(tester, const Scaffold(body: ColonyBuildingsSection()));
      await tester.tap(find.text('Townhall'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buy'));
      await tester.pumpAndSettle();
    }

    testWidgets('is one call', (tester) async {
      await buy(tester);
      expectOnlyCall('buy_hut', {
        'p_market_item_id': 2,
        'p_quantity': 1,
        'p_expected_total': 150,
      });
      expect(find.textContaining('Bought 1'), findsOneWidget);
    });

    testWidgets('says nothing was charged when refused', (tester) async {
      reply = _rejected();
      await buy(tester);
      expect(find.textContaining('you were not charged'), findsOneWidget);
      expect(changes(), hasLength(1));
    });

    testWidgets('shows the new balance after a lost reply', (tester) async {
      reply = () {
        tables['users'] = {'id': 7, 'money': 350};
        return _dropped();
      };
      await buy(tester);
      expect(find.textContaining('could not confirm'), findsOneWidget);
      expect(find.textContaining('not charged'), findsNothing);
      expect(find.text('\$350.00'), findsOneWidget);
    });
  });

  group('launching a campaign', () {
    Future<int> launch(WidgetTester tester) async {
      var launches = 0;
      await pump(
        tester,
        Scaffold(
          body: ColonyMarketingSection(
            colony: Company.fromMap({
              'id': 4,
              'name': 'Oakvale',
              'population': 7,
              'created_at': '2026-01-01T00:00:00Z',
            }),
            onCampaignLaunched: () => launches++,
          ),
        ),
      );
      final today = DateUtils.dateOnly(DateTime.now());
      await tester.tap(find.text('Pick dates'));
      await tester.pumpAndSettle();
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pop(
            DateTimeRange(
              start: today,
              end: DateTime(today.year, today.month, today.day + 2),
            ),
          );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Launch').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Launch'));
      await tester.pumpAndSettle();
      return launches;
    }

    testWidgets('is one call', (tester) async {
      expect(await launch(tester), 1);
      expect(changes().single.url.path, endsWith('/rpc/launch_ad_campaign'));
      expect(find.textContaining('is booked'), findsOneWidget);
    });

    testWidgets('says nothing was charged when refused', (tester) async {
      reply = _rejected();
      expect(await launch(tester), 0);
      expect(find.textContaining('you were not charged'), findsOneWidget);
    });

    testWidgets('does not claim that after a lost reply', (tester) async {
      reply = _dropped;
      expect(await launch(tester), 0);
      expect(find.textContaining('could not confirm'), findsOneWidget);
      expect(find.textContaining('not charged'), findsNothing);
    });
  });
}
