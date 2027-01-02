import 'package:economycraft/classes/inventory_display_order.dart';
import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/screens/inventory/widgets/inventory_item_grid_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

InventoryItem _item(String name, int quantity) => InventoryItem.fromMap({
  'id': 1,
  'created_at': '2026-01-01T00:00:00Z',
  'quantity': quantity,
  'user_id': 7,
  'valid_market_items': {
    'id': 1,
    'created_at': '2026-01-01T00:00:00Z',
    'name': name,
  },
});

void main() {
  test('owned items come first, then the rest, each by name', () {
    final items = [
      _item('Apiary', 0),
      _item('Tavern', 1),
      _item('Warehouse', 0),
      _item('bakery', 40),
    ];

    expect(items.inDisplayOrder().map((item) => item.marketItem.name), [
      'bakery',
      'Tavern',
      'Apiary',
      'Warehouse',
    ]);
    expect(items.first.marketItem.name, 'Apiary');
  });

  for (final (quantity, isFaded) in [(0, true), (1, false)]) {
    testWidgets('an item with quantity $quantity: faded is $isFaded', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 150,
              height: 200,
              child: InventoryItemGridTile(
                inventoryItem: _item('Tavern', quantity),
              ),
            ),
          ),
        ),
      );

      final opacity = tester.widget<Opacity>(find.byType(Opacity)).opacity;
      expect(opacity < 1, isFaded);
    });
  }
}
