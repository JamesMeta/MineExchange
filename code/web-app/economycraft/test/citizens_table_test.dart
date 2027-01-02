import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_detail_panel.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizens_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Product _listing(int id, String name, {required int quantity}) =>
    Product.fromMap({
      'id': id,
      'name': name,
      'price': 5,
      'quantity': quantity,
      'created_at': '2027-01-01',
      'is_sell': true,
    });

ColonyCitizen _citizen(
  int id,
  String name, {
  String? paymentDue,
  List<Product> products = const [],
}) => ColonyCitizen(
  player: Player.fromMap({'id': id, 'minecraft_username': name, 'money': id}),
  loans: [
    if (paymentDue != null)
      Loan.fromMap({
        'id': id,
        'created_at': '2027-01-01',
        'principal': 100,
        'starting_principal': 100,
        'current_interest_rate': 0.01,
        'current_payment_amount': 10,
        'next_payment_due': paymentDue,
        'grace_period': paymentDue,
        'missed_payments': 0,
        'fixed_rate': true,
        'user_id': id,
        'auto_pay': false,
        'total_paid': 0,
        'remaining_installments': 10,
      }),
  ],
  products: products,
);

void main() {
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1400, 1000);
    view.devicePixelRatio = 1;
    addTearDown(view.reset);
  });

  testWidgets('citizens without a payment due sort last both ways', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CitizensTable(
            citizens: [
              _citizen(1, 'None'),
              _citizen(2, 'Late', paymentDue: '2027-02-20'),
              _citizen(3, 'Early', paymentDue: '2027-02-10'),
            ],
            ownerPlayerId: 0,
            jobNames: const {},
            selectedPlayerId: null,
            onCitizenSelected: (_) {},
          ),
        ),
      ),
    );

    List<String> namesInOrder() => ['None', 'Late', 'Early']..sort(
      (a, b) => tester
          .getTopLeft(find.text(a))
          .dy
          .compareTo(tester.getTopLeft(find.text(b)).dy),
    );

    await tester.tap(find.text('Next payment'));
    await tester.pumpAndSettle();
    expect(namesInOrder(), ['Early', 'Late', 'None']);

    await tester.tap(find.text('Next payment'));
    await tester.pumpAndSettle();
    expect(namesInOrder(), ['Late', 'Early', 'None']);
  });

  testWidgets('the citizen panel leaves out sold-out listings', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CitizenDetailPanel(
            citizen: _citizen(
              1,
              'Alex',
              products: [
                _listing(1, 'Bread', quantity: 3),
                _listing(2, 'Cake', quantity: 0),
              ],
            ),
            isOwner: false,
            loadReputationEvents: (_) async => [],
            onBailOut: (_, __) async => false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Listings (1)'), findsOneWidget);
    expect(find.text('Bread'), findsOneWidget);
    expect(find.text('Cake'), findsNothing);
  });
}
