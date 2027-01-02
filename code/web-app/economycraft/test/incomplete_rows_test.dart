import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/order_inventory_lookup.dart';
import 'package:economycraft/screens/inventory/widgets/inventory_item_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _createdAt = '2026-12-31T00:00:00Z';

Map<String, dynamic> _itemRow({String? name = 'Oak Log'}) => {
  'id': 7,
  'created_at': _createdAt,
  'name': name,
  'minecraft_tag': null,
  'avatar_url': null,
};

Map<String, dynamic> _listingRow({
  Map<String, dynamic>? item,
  Map<String, dynamic>? owner,
}) => {
  'id': 1,
  'created_at': _createdAt,
  'name': null,
  'description': null,
  'price': 5,
  'quantity': 3,
  'is_sell': null,
  'valid_market_items': item,
  'users': owner,
};

Map<String, dynamic> _inventoryRow({Map<String, dynamic>? item}) => {
  'id': 1,
  'created_at': _createdAt,
  'quantity': null,
  'user_id': null,
  'valid_market_items': item,
};

void main() {
  test('an item without a name, tag or picture gets fallbacks', () {
    final item = MarketItem.fromMap(_itemRow(name: null));

    expect(item.name, MarketItem.unknownName);
    expect(item.minecraftTag, '');
    expect(item.avatarUrl, '');
    expect(item.isUnknown, isFalse);
  });

  test('a listing without a name is shown under its item name', () {
    final product = Product.fromMap(
      _listingRow(item: _itemRow(), owner: {'id': 2}),
    );

    expect(product.name, 'Oak Log');
    expect(product.description, '');
    expect(product.canBeOrdered, isTrue);
  });

  test('a listing without an owner or item loads but cannot be ordered', () {
    final ownerless = Product.fromMap(_listingRow(item: _itemRow()));
    final itemless = Product.fromMap(_listingRow(owner: {'id': 2}));

    expect(ownerless.hasOwner, isFalse);
    expect(ownerless.canBeOrdered, isFalse);
    expect(itemless.name, MarketItem.unknownName);
    expect(itemless.canBeOrdered, isFalse);
  });

  test('an order for an unknown item never matches an unknown held item', () {
    final order = Order.fromMap({'id': 1, 'product': _listingRow()});
    final held = InventoryItem.fromMap(_inventoryRow());

    expect(held.quantity, 0);
    expect(held.marketItem.isUnknown, isTrue);
    expect([held].itemForOrder(order), isNull);
  });

  test('an order keeps its item when its listing changes or is removed', () {
    final held = InventoryItem.fromMap(_inventoryRow(item: _itemRow()));
    final otherItem = {..._itemRow(name: 'Dirt'), 'id': 8};

    for (final listing in [null, _listingRow(item: otherItem)]) {
      final order = Order.fromMap({
        'id': 1,
        'item': _itemRow(),
        'product': listing,
      });
      expect(order.marketItem.name, 'Oak Log');
      expect([held].itemForOrder(order), held);
    }
  });

  testWidgets('an item without a picture shows an icon', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: InventoryItemImage(imageUrl: '')),
    );

    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
  });
}
