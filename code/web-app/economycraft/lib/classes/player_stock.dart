import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/my_listing.dart';
import 'package:economycraft/classes/sellable_stock.dart';
import 'package:economycraft/services/supabase_helper.dart';

/// What the signed-in player can still sell, by market item.
class PlayerStock {
  final Map<int, int> _held;
  final Map<int, int> _sold;
  final Map<int, int> _listed;

  const PlayerStock._(this._held, this._sold, this._listed);

  /// Null if any part could not be loaded: the player would be told they can
  /// sell more or less than they can.
  ///
  /// [countsListings] also makes items on the player's own sell listings
  /// unavailable, so they can't be listed twice.
  static Future<PlayerStock?> load({required bool countsListings}) async {
    final (inventory, sold, listings) =
        await (
          SupabaseHelper.inventory.getUserInventory(),
          SupabaseHelper.order.getUndeliveredSaleQuantities(),
          countsListings
              ? SupabaseHelper.product.getMyListings()
              : Future.value(const <MyListing>[]),
        ).wait;
    if (inventory == null || sold == null || listings == null) return null;

    return PlayerStock._(_sumHeld(inventory), sold, _sumListed(listings));
  }

  SellableStock forItem(int marketItemId) => SellableStock(
    held: _held[marketItemId] ?? 0,
    sold: _sold[marketItemId] ?? 0,
    listed: _listed[marketItemId] ?? 0,
  );

  static Map<int, int> _sumHeld(List<InventoryItem> inventory) {
    final quantities = <int, int>{};
    for (final item in inventory) {
      if (item.marketItem.isUnknown) continue;
      _add(quantities, item.marketItem.id, item.quantity);
    }
    return quantities;
  }

  static Map<int, int> _sumListed(List<MyListing> listings) {
    final quantities = <int, int>{};
    for (final MyListing(:product) in listings) {
      if (!product.isSell || product.marketItem.isUnknown) continue;
      _add(quantities, product.marketItem.id, product.quantity);
    }
    return quantities;
  }

  static void _add(Map<int, int> quantities, int marketItemId, int quantity) {
    quantities.update(
      marketItemId,
      (total) => total + quantity,
      ifAbsent: () => quantity,
    );
  }
}
