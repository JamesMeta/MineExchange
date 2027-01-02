import 'package:economycraft/classes/modals/inventory_item.dart';

/// The order the inventory is shown in. Players have a row for every market
/// item, so the ones they own come first.
extension InventoryDisplayOrder on Iterable<InventoryItem> {
  /// A sorted copy: owned items, then items with quantity 0, each by name.
  List<InventoryItem> inDisplayOrder() => [...this]..sort(_compare);

  static int _compare(InventoryItem a, InventoryItem b) {
    final isOwned = a.quantity > 0;
    if (isOwned != b.quantity > 0) return isOwned ? -1 : 1;
    return a.marketItem.name.toLowerCase().compareTo(
      b.marketItem.name.toLowerCase(),
    );
  }
}
