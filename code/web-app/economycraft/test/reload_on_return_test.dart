import 'dart:async';

import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Screen extends StatefulWidget {
  final String name;
  final Map<String, int> returns;

  const _Screen(this.name, this.returns);

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> with ReloadOnReturn<_Screen> {
  // Calls setState like the real screens, so one at a bad time would throw.
  @override
  void onReturn() => setState(
    () => widget.returns.update(widget.name, (n) => n + 1, ifAbsent: () => 1),
  );

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(widget.name));
}

void main() {
  late Map<String, int> returns;
  late GoRouter router;

  Future<void> pumpApp(WidgetTester tester) async {
    returns = {};
    router = GoRouter(
      initialLocation: '/home',
      observers: [appRouteObserver],
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, __) => _Screen('home', returns),
          routes: [
            GoRoute(
              path: 'loans',
              builder: (_, __) => _Screen('loans', returns),
              routes: [
                GoRoute(
                  path: 'view/:loanId',
                  builder: (_, __) => const Scaffold(body: Text('view')),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('opening a screen does not count as a return', (tester) async {
    await pumpApp(tester);
    router.go('/home/loans');
    await tester.pumpAndSettle();
    expect(returns, isEmpty);
  });

  testWidgets('reloads after pop and after go', (tester) async {
    await pumpApp(tester);
    router.go('/home/loans');
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(returns, {'home': 1});

    router.go('/home/loans');
    await tester.pumpAndSettle();
    router.go('/home');
    await tester.pumpAndSettle();
    expect(returns, {'home': 2});
  });

  testWidgets('going back two levels reloads only the uncovered screen', (
    tester,
  ) async {
    await pumpApp(tester);
    router.go('/home/loans/view/12');
    await tester.pumpAndSettle();
    router.go('/home');
    await tester.pumpAndSettle();
    expect(returns, {'home': 1});
  });

  testWidgets('reloads when browser Back closes a pushed screen', (
    tester,
  ) async {
    await pumpApp(tester);
    router.go('/home/loans');
    await tester.pumpAndSettle();
    final loansEntry = router.routeInformationProvider.value;
    unawaited(router.push('/home/loans/view/12'));
    await tester.pumpAndSettle();
    expect(find.text('view'), findsOneWidget);

    // The browser hands the app the address and state of the earlier entry.
    await router.routeInformationProvider.didPushRouteInformation(loansEntry);
    await tester.pumpAndSettle();
    expect(find.text('view'), findsNothing);
    expect(returns, {'loans': 1});
  });

  testWidgets('reloads when the closed screen had a dialog open', (
    tester,
  ) async {
    await pumpApp(tester);
    router.go('/home/loans');
    await tester.pumpAndSettle();
    unawaited(
      showDialog<bool>(
        context: tester.element(find.text('loans')),
        builder: (_) => const AlertDialog(title: Text('dialog')),
      ),
    );
    await tester.pumpAndSettle();
    router.go('/home');
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsNothing);
    expect(returns, {'home': 1});
  });

  testWidgets('old data stays up while the new data loads', (tester) async {
    Future<void> show(Future<String?> future) => tester.pumpWidget(
      MaterialApp(
        home: FutureContent<String>(
          future: future,
          skeleton: const Text('skeleton'),
          error: const Text('error'),
          builder: (_, data) => Text(data),
        ),
      ),
    );
    await show(Future.value('old'));
    await tester.pumpAndSettle();

    final reload = Completer<String?>();
    await show(reload.future);
    await tester.pumpAndSettle();
    expect(find.text('old'), findsOneWidget);
    expect(find.text('skeleton'), findsNothing);

    reload.complete('new');
    await tester.pumpAndSettle();
    expect(find.text('new'), findsOneWidget);
  });
}
