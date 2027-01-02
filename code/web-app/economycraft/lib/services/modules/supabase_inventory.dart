import 'package:economycraft/classes/blockhut.dart';
import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/price_vs_time.dart';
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
  /// them: starting loan items and bought huts. Each map needs a
  /// `minecraft_tag` and a `quantity`. Either all are added or none are.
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

  Future<InventoryItem?> getInventoryItemByInventoryId(int inventoryId) async {
    try {
      final response =
          await _client
              .from("inventory")
              .select("*, valid_market_items:market_item_id(*)")
              .eq("id", inventoryId)
              .limit(1)
              .maybeSingle();

      if (response != null && response.isNotEmpty) {
        return InventoryItem.fromMap(response);
      }

      return null;
    } catch (e) {
      developer.log("Error getting inventory item by item id: $e");
      return null;
    }
  }

  Future<InventoryItem?> getUserInventoryItemByMarketItemId(
    int marketItemId,
    int userId,
  ) async {
    try {
      final response =
          await _client
              .from("inventory")
              .select("*, valid_market_items:market_item_id(*)")
              .eq("market_item_id", marketItemId)
              .eq("user_id", userId)
              .limit(1)
              .maybeSingle();

      if (response != null && response.isNotEmpty) {
        return InventoryItem.fromMap(response);
      }

      return null;
    } catch (e) {
      developer.log("Error getting inventory item by item id: $e");
      return null;
    }
  }

  // these are one of those things that 100% should not be on the client side
  // however considering this is just a hobby project to use with friends im not overly worried about being hacked
  // worst case if someone uses this power to cause damage our fun is just ruined but nothing more.
  // Also must find out user quantity prior to using this function since it doesn't calculate the new quantity for you
  Future<bool?> updateInventoryQuantity(
    int inventoryId,
    int newQuantity,
  ) async {
    try {
      final response =
          await _client
              .from("inventory")
              .update({'quantity': newQuantity})
              .eq("id", inventoryId)
              .select('*')
              .maybeSingle();

      if (response != null && response.isNotEmpty) {
        return response['quantity'] == newQuantity;
      }

      return false;
    } catch (e) {
      developer.log("Error updating user inventory quantity: $e");
      return null;
    }
  }

  Future<void> rollbackInventoryQuantityChange({
    required int inventoryId,
    required int oldQuantity,
    bool necessary = true,
  }) async {
    if (necessary == true) {
      await SupabaseHelper.inventory.updateInventoryQuantity(
        inventoryId,
        oldQuantity,
      );
    }
  }

  Future<bool?> transferItemsFromInventory({
    required int inventoryId,
    required int quantity,
    required int recipientId,
  }) async {
    try {
      if (quantity <= 0) return false;

      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0 || recipientId == userRowId) return false;

      // Step 1: Check the sender owns this row and has enough to give

      final inventoryItem = await SupabaseHelper.inventory
          .getInventoryItemByInventoryId(inventoryId);

      if (inventoryItem != null &&
          inventoryItem.userId == userRowId &&
          inventoryItem.quantity >= quantity) {
        // Step 2: Get recipients row for this inventory item

        final recipientInventoryRow = await SupabaseHelper.inventory
            .getUserInventoryItemByMarketItemId(
              inventoryItem.marketItem.id,
              recipientId,
            );

        if (recipientInventoryRow != null) {
          // Step 3: Update quantities for sender and receiver

          final userNewQuantity = inventoryItem.quantity - quantity;
          final recipientNewQuantity =
              recipientInventoryRow.quantity + quantity;

          final userResponse = await SupabaseHelper.inventory
              .updateInventoryQuantity(inventoryItem.id, userNewQuantity);
          final recipientResponse = await SupabaseHelper.inventory
              .updateInventoryQuantity(
                recipientInventoryRow.id,
                recipientNewQuantity,
              );

          // Step 4: Check if completed successfully, attempt to rollback if not.

          if (userResponse != true || recipientResponse != true) {
            await SupabaseHelper.inventory.rollbackInventoryQuantityChange(
              inventoryId: inventoryId,
              oldQuantity: inventoryItem.quantity,
              necessary: userResponse == true,
            );
            await SupabaseHelper.inventory.rollbackInventoryQuantityChange(
              inventoryId: recipientInventoryRow.id,
              oldQuantity: recipientInventoryRow.quantity,
              necessary: recipientResponse == true,
            );

            return false;
          }

          return true;
        }

        return false;
      }

      return false;
    } catch (e) {
      developer.log("Error transferring Items from inventory: $e");
      return null;
    }
  }

  // ── Database functions (RPC) ───────────────────────────────────────────────

  /// Calls `add_inventory_items`, which finds each item by its tag. Throws if
  /// one is unknown. Returns how many inventory rows changed.
  Future<int> _addInventoryItemsRpc({
    required List<Map<String, dynamic>> items,
  }) async {
    // TODO: Run schema/functions/inventory_rows.sql in Supabase when this
    // version is deployed. Until then starting loan items, hut purchases and
    // the Buildings tab fail.
    final response = await _client.rpc(
      'add_inventory_items',
      params: {'p_items': items},
    );
    return response as int;
  }
}
