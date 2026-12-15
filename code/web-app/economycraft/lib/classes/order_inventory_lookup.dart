import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/order.dart';

/// Finds the inventory row holding the item an [Order] is for.
extension OrderInventoryLookup on Iterable<InventoryItem> {
  InventoryItem? itemForOrder(Order order) {
    final marketItemId = order.product?.marketItem.id;
    if (marketItemId == null) return null;

    for (final item in this) {
      if (item.marketItem.id == marketItemId) return item;
    }
    return null;
  }

  /// How many of the order's item are held, or 0 if there is no row for it.
  int quantityForOrder(Order order) => itemForOrder(order)?.quantity ?? 0;
}
