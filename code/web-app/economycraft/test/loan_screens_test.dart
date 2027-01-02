// The service modules import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/loan_screens_test.dart
// http and shared_preferences come with supabase_flutter and are only needed to
// fake the server and the browser's storage.
// ignore_for_file: depend_on_referenced_packages
@TestOn('browser')
library;

import 'dart:convert';

import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/common_widgets/inline_error_message.dart';
import 'package:economycraft/screens/loan/create/create_loan_screen.dart';
import 'package:economycraft/screens/loan/create/widgets/terms_notice.dart';
import 'package:economycraft/screens/loan/loan_screen.dart';
import 'package:economycraft/screens/loan/view/view_loan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A loan with \$1,100 left, of which \$100 is interest, due in 11 payments of
/// \$100.
Map<String, Object> _loan(
  int id, {
  double principal = 1100,
  double totalPaid = 0,
  double pledge = 0,
  bool autoPay = false,
}) => {
  'id': id,
  'created_at': '2027-01-01',
  'user_id': 7,
  'principal': principal,
  'starting_principal': 1000,
  'current_interest_rate': 0,
  'current_payment_amount': pledge,
  'next_payment_due': '2027-01-08',
  'missed_payments': 0,
  'fixed_rate': true,
  'auto_pay': autoPay,
  'total_paid': totalPaid,
  'remaining_installments': 11,
};

/// The loan screens, against a fake server that returns [loans].
void main() {
  var loans = <Map<String, Object>>[];
  var loansStatus = 200;
  var requests = <http.Request>[];

  http.Response respond(http.Request request) {
    requests.add(request);
    final (int status, Object body) = switch (request.url.pathSegments.last) {
      'users' => (200, {'id': 7, 'money': 500, 'account_setup_complete': true}),
      'loans' => (loansStatus, loans),
      'get_max_weekly_payment' => (200, 100),
      'economy_metrics' => (
        200,
        [
          {'interest_rate': 0.05, 'inflation': 0.02, 'cost_multiplier': 1},
        ],
      ),
      'create_loan' => (200, 12),
      _ => (200, const []),
    };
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
    loans = [];
    loansStatus = 200;
    requests = [];
  });

  late GoRouter router;

  Future<void> openApp(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    router = GoRouter(
      initialLocation: location,
      observers: [appRouteObserver],
      routes: [
        GoRoute(
          path: '/home/loans',
          builder: (_, __) => const LoanScreen(),
          routes: [
            GoRoute(
              path: 'view/:loanId',
              builder:
                  (_, state) => ViewLoanScreen(
                    loanId: int.tryParse(state.pathParameters['loanId']!),
                  ),
            ),
            GoRoute(
              path: 'create',
              builder: (_, __) => const CreateLoanScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  group('the loan page', () {
    testWidgets('opens from its address alone', (tester) async {
      loans = [_loan(3), _loan(12)];
      await openApp(tester, '/home/loans/view/12');
      expect(find.text('Loan #12'), findsOneWidget);
      // Charged, but not paid
      expect(find.text('Interest Charged So Far'), findsOneWidget);
      expect(find.text('\$100.00'), findsNWidgets(2));
      expect(find.textContaining('Grace'), findsNothing);
    });

    testWidgets('puts the loan in the address and goes back to the list', (
      tester,
    ) async {
      loans = [_loan(12)];
      await openApp(tester, '/home/loans');
      await tester.tap(find.text('Loan #12'));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/home/loans/view/12',
      );
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Your Current Loans'), findsOneWidget);
    });

    for (final id in ['99', 'abc']) {
      testWidgets('says there is no loan $id', (tester) async {
        loans = [_loan(12)];
        await openApp(tester, '/home/loans/view/$id');
        await tester.tap(find.text('See your loans'));
        await tester.pumpAndSettle();
        expect(find.text('Your Current Loans'), findsOneWidget);
      });
    }

    testWidgets('can retry after a failed load', (tester) async {
      loans = [_loan(12)];
      loansStatus = 400;
      await openApp(tester, '/home/loans/view/12');
      expect(find.text('Could not load this loan.'), findsOneWidget);
      loansStatus = 200;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Loan #12'), findsOneWidget);
    });

    for (final (pledge, autoPay, note) in [
      (0.0, false, 'Nothing pledged yet'),
      (40.0, false, '\$60.00 more than your pledge'),
      (100.0, false, 'Covered by your pledge'),
      (0.0, true, 'Auto-pay will take this'),
    ]) {
      testWidgets('with a pledge of $pledge, auto-pay $autoPay', (
        tester,
      ) async {
        loans = [_loan(12, pledge: pledge, autoPay: autoPay)];
        await openApp(tester, '/home/loans/view/12');
        expect(find.text(note), findsOneWidget);
      });
    }

    testWidgets('of a paid off loan only shows totals', (tester) async {
      loans = [_loan(12, principal: 0, totalPaid: 1100, pledge: 50)];
      await openApp(tester, '/home/loans/view/12');
      expect(find.text('Paid off'), findsOneWidget);
      expect(find.text('Total Interest Charged'), findsOneWidget);
      expect(find.text('\$100.00'), findsOneWidget);
      for (final text in ['Auto-Pay', 'Pledge', 'Due', 'Installment']) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }
    });
  });

  testWidgets('the list keeps paid off loans apart', (tester) async {
    loans = [_loan(1, principal: 0), _loan(2)];
    await openApp(tester, '/home/loans');
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Loan #2'), lessThan(top('Paid Off')));
    expect(top('Paid Off'), lessThan(top('Loan #1')));

    loans = [_loan(1, principal: 0)];
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('No active loans'), findsOneWidget);
    expect(find.text('Loan #1'), findsOneWidget);
  });

  // At 5% a week, \$100 a week borrows \$507.56 over 6 weeks, \$886.32 over 12.
  group('a new loan', () {
    final amountField = find.byType(TextField);

    Finder notice(String text) => find.descendant(
      of: find.byType(TermsNotice),
      matching: find.textContaining(text),
    );

    String typedAmount(WidgetTester tester) =>
        tester.widget<TextField>(amountField).controller!.text;

    Future<void> submitAmount(WidgetTester tester, String amount) async {
      await tester.enterText(amountField, amount);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    testWidgets('starts at a round amount, with nothing adjusted', (
      tester,
    ) async {
      await openApp(tester, '/home/loans/create');
      expect(typedAmount(tester), '250.00');
      expect(find.byType(TermsNotice), findsNothing);
      expect(
        find.textContaining('adds 2 percentage points to the weekly rate'),
        findsOneWidget,
      );
    });

    testWidgets('says when a typed amount changes the terms', (tester) async {
      await openApp(tester, '/home/loans/create');
      await submitAmount(tester, '600');
      expect(typedAmount(tester), '600.00');
      expect(notice('Duration extended to 8 weeks'), findsOneWidget);
      expect(notice('Amount'), findsNothing);

      await submitAmount(tester, '5000');
      expect(typedAmount(tester), '886.32');
      expect(notice('lowered to \$886.32'), findsOneWidget);

      await submitAmount(tester, '0');
      expect(notice('raised to \$1.00'), findsOneWidget);

      await submitAmount(tester, '300');
      expect(find.byType(TermsNotice), findsNothing);
    });

    testWidgets('says when a fixed rate changes the terms', (tester) async {
      await openApp(tester, '/home/loans/create');
      await submitAmount(tester, '886.32');
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(notice('Amount lowered'), findsOneWidget);
      expect(find.textContaining('Locked at 7.00% / week'), findsOneWidget);
    });

    testWidgets('dragging the duration back restores the amount', (
      tester,
    ) async {
      await openApp(tester, '/home/loans/create');
      await submitAmount(tester, '500');
      final slider = find.byType(Slider).last;
      final drag = await tester.startGesture(tester.getCenter(slider));
      await drag.moveBy(const Offset(-300, 0));
      await tester.pump();
      expect(notice('Amount lowered'), findsOneWidget);
      expect(typedAmount(tester), isNot('500.00'));
      await drag.moveBy(const Offset(300, 0));
      await tester.pump();
      expect(typedAmount(tester), '500.00');
      expect(find.byType(TermsNotice), findsNothing);
      await drag.up();
      await tester.pumpAndSettle();
    });

    testWidgets('shows an adjusted amount before asking to confirm it', (
      tester,
    ) async {
      await openApp(tester, '/home/loans/create');
      await tester.enterText(amountField, '5000');
      await tester.tap(find.text('Create Loan'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(InlineErrorMessage), findsOneWidget);

      await tester.tap(find.text('Create Loan'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
    });

    testWidgets('is confirmed with its rate and total', (tester) async {
      // The test font is about twice as wide as the app's.
      tester.platformDispatcher.textScaleFactorTestValue = 0.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openApp(tester, '/home/loans/create');
      await submitAmount(tester, '500');
      await tester.tap(find.text('Create Loan'));
      await tester.pumpAndSettle();
      // 6 payments of \$98.51
      expect(find.text('5.00% / week, variable'), findsOneWidget);
      expect(find.text('Total to Repay (estimate)'), findsOneWidget);
      Finder inDialog(String text) =>
          find.descendant(of: find.byType(Dialog), matching: find.text(text));
      expect(inDialog('\$591.06'), findsOneWidget);
      expect(inDialog('\$91.06'), findsOneWidget);
      final content = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(Divider),
      );
      expect(tester.getSize(content).width, 420);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        requests.where((r) => r.url.path.endsWith('create_loan')),
        isEmpty,
      );
    });
  });
}
