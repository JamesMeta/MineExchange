import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/orders_needing_attention.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/linegraph_1_widget.dart';
import 'package:economycraft/screens/home/widgets/economy_metrics_card.dart';
import 'package:economycraft/screens/home/widgets/networth_graph_card.dart';
import 'package:economycraft/screens/home/widgets/orders_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// An order due [dueInDays] from now; negative is in the past.
Order _order(
  int id, {
  required int dueInDays,
  bool complete = false,
  bool received = false,
}) => Order.fromMap({
  'id': id,
  'quantity': id,
  'order_timeout':
      DateTime.now().add(Duration(days: dueInDays)).toIso8601String(),
  'complete': complete,
  'received': received,
  'item': {'id': 1, 'created_at': '2026-01-01T00:00:00Z', 'name': 'Item $id'},
});

void main() {
  Future<void> show(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child))),
    );
    await tester.pumpAndSettle();
  }

  group('orders', () {
    final orders = [
      _order(1, dueInDays: 5),
      _order(2, dueInDays: 2),
      _order(3, dueInDays: -9, complete: true),
      _order(4, dueInDays: -9, complete: true, received: true),
      _order(5, dueInDays: -1),
      _order(6, dueInDays: -3),
    ];

    for (final (role, ids) in [
      (OrderRole.seller, [6, 5, 2, 1]),
      (OrderRole.buyer, [6, 5, 3, 2, 1]),
    ]) {
      test('most urgent first for the ${role.name}', () {
        expect(orders.needingAttention(role).map((order) => order.id), ids);
      });
    }

    testWidgets('the card keeps the oldest overdue order and opens it', (
      tester,
    ) async {
      Order? opened;
      await show(
        tester,
        OrdersSummaryCard(
          title: 'Orders To Fulfil',
          icon: Icons.local_shipping,
          ordersFuture: Future.value([_order(7, dueInDays: 1), ...orders]),
          role: OrderRole.seller,
          emptyMessage: '',
          onRetry: () {},
          onViewAll: () {},
          onViewOrder: (order) => opened = order,
        ),
      );
      // The least urgent of the five doesn't fit, and 3 is delivered.
      expect(find.text('1× Item 1'), findsNothing);
      expect(find.text('3× Item 3'), findsNothing);
      expect(find.text('1 Delivered'), findsOneWidget);

      await tester.tap(find.text('6× Item 6'));
      expect(opened?.id, 6);
    });
  });

  for (final (inflation, icon) in [
    (0.02, Icons.trending_up),
    (-0.02, Icons.trending_down),
    (0.0, Icons.trending_flat),
  ]) {
    testWidgets('the arrow for an inflation of $inflation', (tester) async {
      await show(
        tester,
        EconomyMetricsCard(
          metricsFuture: Future.value((
            interestRate: 0.05,
            inflation: inflation,
            costMultiplier: 1.0,
          )),
          onRetry: () {},
        ),
      );
      expect(find.byIcon(icon), findsOneWidget);
    });
  }

  group('net worth', () {
    List<PriceVsTime> history(List<double> values) => [
      for (final (index, value) in values.indexed)
        PriceVsTime(
          time: DateTime.now().subtract(
            Duration(days: 2 * (values.length - index) - 1),
          ),
          price: value,
        ),
    ];

    testWidgets('a single point has no change', (tester) async {
      Widget card(List<double> values) => NetworthGraphCard(
        networthFuture: Future.value(history(values)),
        onRetry: () {},
      );
      await show(tester, card([300]));
      expect(find.text('\$300.00'), findsOneWidget);
      expect(find.textContaining('past 1M'), findsNothing);
      expect(tester.takeException(), isNull);

      await show(tester, card([300, 330]));
      expect(find.textContaining('past 1M'), findsOneWidget);
    });

    for (final (values, minimum) in [
      ([-500.0, -100.0], -600.0),
      ([-500.0, 300.0], -600.0),
      ([-500.0], -600.0),
      ([0.0, 300.0], null),
    ]) {
      testWidgets('the fill for $values ends at $minimum', (tester) async {
        await show(
          tester,
          SizedBox(
            height: 300,
            child: Linegraph1Widget(title: '', data: history(values)),
          ),
        );
        final chart = tester.widget<SfCartesianChart>(
          find.byType(SfCartesianChart),
        );
        expect(chart.primaryXAxis.crossesAt, minimum);
        expect((chart.primaryYAxis as NumericAxis).minimum, minimum);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
