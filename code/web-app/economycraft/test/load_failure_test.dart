import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/owned_colony.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/screens/home/widgets/colony_summary_card.dart';
import 'package:economycraft/screens/home/widgets/networth_graph_card.dart';
import 'package:economycraft/screens/order/widgets/order_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fails to load first, then loads [retried] when "Try again" is pressed.
class _RetryHost<T> extends StatefulWidget {
  final T retried;
  final Widget Function(Future<T?> future, VoidCallback onRetry) builder;

  const _RetryHost({required this.retried, required this.builder});

  @override
  State<_RetryHost<T>> createState() => _RetryHostState<T>();
}

class _RetryHostState<T> extends State<_RetryHost<T>> {
  late Future<T?> _future = Future.value();

  void _retry() => setState(() {
    _future = Future.value(widget.retried);
  });

  @override
  Widget build(BuildContext context) => widget.builder(_future, _retry);
}

void main() {
  /// Checks that a failure shows [error] and not [empty], and that retrying
  /// with an empty result shows only [empty].
  Future<void> expectErrorThenEmpty(
    WidgetTester tester,
    Widget host, {
    required String error,
    required String empty,
  }) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SizedBox.expand(child: host))),
    );
    await tester.pumpAndSettle();
    expect(find.text(error), findsOneWidget);
    expect(find.textContaining(empty), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text(error), findsNothing);
    expect(find.textContaining(empty), findsOneWidget);
  }

  testWidgets('orders', (tester) async {
    await expectErrorThenEmpty(
      tester,
      _RetryHost<List<Order>>(
        retried: const [],
        builder:
            (future, onRetry) => OrderList(
              role: OrderRole.buyer,
              ordersFuture: future,
              inventoryFuture: Future.value(const []),
              onRetry: onRetry,
              onDeliver: (_) async {},
              onReceive: (_) async {},
              onCancel: (_) async {},
              onViewDetails: (_) {},
            ),
      ),
      error: 'Could not load your orders.',
      empty: 'You have not bought anything yet.',
    );
  });

  testWidgets('net worth card', (tester) async {
    await expectErrorThenEmpty(
      tester,
      _RetryHost<List<PriceVsTime>>(
        retried: const [],
        builder:
            (future, onRetry) => SingleChildScrollView(
              child: NetworthGraphCard(
                networthFuture: future,
                onRetry: onRetry,
              ),
            ),
      ),
      error: 'Could not load your net worth history.',
      empty: 'No net worth history for this time range yet.',
    );
  });

  Widget colonyCard(OwnedColony retried) => _RetryHost<OwnedColony>(
    retried: retried,
    builder:
        (future, onRetry) => ColonySummaryCard(
          colonyFuture: future,
          onRetry: onRetry,
          onViewColony: (_) {},
        ),
  );

  testWidgets('colony card without a colony', (tester) async {
    await expectErrorThenEmpty(
      tester,
      colonyCard((colony: null)),
      error: 'Could not load your colony.',
      empty: 'You do not own a colony yet.',
    );
    expect(find.text('Manage'), findsNothing);
  });

  testWidgets('colony card with a colony', (tester) async {
    await expectErrorThenEmpty(
      tester,
      colonyCard((colony: Company.fromMap({'id': 1, 'name': 'Oakvale'}))),
      error: 'Could not load your colony.',
      empty: 'Oakvale',
    );
    expect(find.text('Manage'), findsOneWidget);
  });
}
