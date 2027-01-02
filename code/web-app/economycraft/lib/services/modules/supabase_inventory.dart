import 'package:economycraft/classes/blockhut.dart';
import 'package:economycraft/classes/hut_purchase_result.dart';
import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/classes/usual_price.dart';
import 'package:economycraft/services/rpc_rejection.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;

class SupabaseInventory {
  static final _client = Supabase.instance.client;

  Future<List<InventoryItem>?> getUserInventory() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;

      final response = await _client
          .from("inventory")
          .select("*, valid_market_items:market_item_id(*)")
          .eq("user_id", userRowId);

      return response
          .map((inventoryMap) => InventoryItem.fromMap(inventoryMap))
          .toList();
    } catch (e) {
      developer.log('Error fetching user inventory $e');
      return null;
    }
  }

  /// The item's average sale price per hour, oldest first, from its most
  /// recent sales. Null if it could not be loaded.
  Future<List<PriceVsTime>?> getMarketItemPriceHistory(int marketItemId) async {
    try {
      final response = await _client
          .from("market_item_price_history")
          .select("*")
          .eq("market_item_id", marketItemId)
          .not("sold_price", "is", null)
          .order("created_at", ascending: false)
          .limit(3000);

      // Aggregate price histories that have the same hour and find the average price for that hour
      final Map<String, List<double>> hourlyPrices = {};

      // The newest rows are fetched; reversed so the chart runs oldest to newest
      for (var priceHistoryMap in response.reversed) {
        final priceHistory = PriceVsTime(
          time: DateTime.parse(priceHistoryMap['created_at']),
          price: priceHistoryMap['sold_price'],
        );

        final hourKey =
            '${priceHistory.time.year}-${priceHistory.time.month}-${priceHistory.time.day}-${priceHistory.time.hour}';
        if (!hourlyPrices.containsKey(hourKey)) {
          hourlyPrices[hourKey] = [];
        }
        hourlyPrices[hourKey]!.add(priceHistory.price);
      }

      // Calculate the average price for each hour
      final List<PriceVsTime> aggregatedPrices =
          hourlyPrices.entries.map((entry) {
            final hourKey = entry.key;
            final prices = entry.value;
            final averagePrice = prices.reduce((a, b) => a + b) / prices.length;

            // Parse the hour key to create a DateTime object
            final parts = hourKey.split('-');
            final year = int.parse(parts[0]);
            final month = int.parse(parts[1]);
            final day = int.parse(parts[2]);
            final hour = int.parse(parts[3]);
            final time = DateTime(year, month, day, hour);

            return PriceVsTime(time: time, price: averagePrice);
          }).toList();

      return aggregatedPrices;
    } catch (e) {
      developer.log(
        'Error fetching price history for market item $marketItemId: $e',
      );
      return null;
    }
  }

  /// What each item usually sells for, by market item id. Items without recent
  /// sales are left out. Null if it could not be loaded.
  Future<Map<int, UsualPrice>?> getUsualPrices() async {
    try {
      final response = await _getUsualPricesRpc(days: UsualPrice.days);
      return {
        for (final row in response)
          row['market_item_id'] as int: UsualPrice.fromMap(row),
      };
    } catch (e) {
      developer.log('Error fetching usual prices: $e');
      return null;
    }
  }

  Future<List<MarketItem>?> getMarketItems() async {
    try {
      final response = await _client.from("valid_market_items").select("*");

      return response
          .map((marketItemMap) => MarketItem.fromMap(marketItemMap))
          .toList();
    } catch (e) {
      developer.log('Error fetching market items: $e');
      return null;
    }
  }

  /// Every hut sold in the Buildings tab, sorted by name: the market items
  /// with a hut price. Null if they could not be loaded.
  Future<List<Blockhut>?> getBlockhuts() async {
    try {
      final response = await _client
          .from("valid_market_items")
          .select()
          .not("hut_price", "is", null);

      return response.map(Blockhut.fromMap).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    } catch (e) {
      developer.log('Error fetching blockhuts: $e');
      return null;
    }
  }

  /// Adds [items] to the signed-in player's inventory, without charging for
  /// them: starting loan items. Each map needs a `minecraft_tag` and a
  /// `quantity`. Either all are added or none are.
  Future<bool?> forceAddItemToInventory(
    List<Map<String, dynamic>> items,
  ) async {
    try {
      await _addInventoryItemsRpc(items: items);
      return true;
    } catch (e) {
      developer.log('Error adding items to inventory: $e');
      return false;
    }
  }

  /// Charges the signed-in player for [quantity] of [hut] and adds them to
  /// their inventory, or changes nothing. The database works out the price and
  /// refuses if it isn't the one in [hut].
  Future<HutPurchaseResult> buyHut({
    required Blockhut hut,
    required int quantity,
  }) async {
    try {
      await _buyHutRpc(
        marketItemId: hut.id,
        quantity: quantity,
        expectedTotal: hut.price * quantity,
      );
      return HutPurchaseResult.purchased;
    } catch (e) {
      developer.log('Error buying hut ${hut.id}: $e');
      final rejection = RpcRejection.fromError(e);
      if (!rejection.isConfirmed) return HutPurchaseResult.unconfirmed;
      return switch (rejection.reason) {
        'insufficient_funds' => HutPurchaseResult.insufficientFunds,
        'price_changed' => HutPurchaseResult.priceChanged,
        _ => HutPurchaseResult.failed,
      };
    }
  }

  // ── Database functions (RPC) ───────────────────────────────────────────────

  /// Calls `add_inventory_items`, which finds each item by its tag. Throws if
  /// one is unknown. Returns how many inventory rows changed.
  Future<int> _addInventoryItemsRpc({
    required List<Map<String, dynamic>> items,
  }) async {
    // TODO: Run schema/functions/inventory_rows.sql in Supabase when this
    // version is deployed. Until then starting loan items and the
    // Buildings tab fail.
    final response = await _client.rpc(
      'add_inventory_items',
      params: {'p_items': items},
    );
    return response as int;
  }

  /// Calls `get_usual_prices`, which returns one entry per item sold in the
  /// last [days] days.
  Future<List<Map<String, dynamic>>> _getUsualPricesRpc({
    required int days,
  }) async {
    // TODO: Run schema/functions/market_prices.sql in Supabase. Until then
    // listings aren't compared with the usual price.
    final response = await _client.rpc(
      'get_usual_prices',
      params: {'p_days': days},
    );
    return (response as List).cast<Map<String, dynamic>>();
  }

  /// Calls `buy_hut`, which returns nothing and throws if it failed.
  Future<void> _buyHutRpc({
    required int marketItemId,
    required int quantity,
    required double expectedTotal,
  }) async {
    // TODO: Run schema/functions/atomic_actions.sql in Supabase before this
    // version is deployed. Until then hut purchases fail.
    await _client.rpc(
      'buy_hut',
      params: {
        'p_market_item_id': marketItemId,
        'p_quantity': quantity,
        'p_expected_total': expectedTotal,
      },
    );
  }
}
