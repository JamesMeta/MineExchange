import 'package:economycraft/services/modules/supabase_player.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_delivery_result.dart';
import 'package:economycraft/classes/order_placement_result.dart';
import 'package:economycraft/services/rpc_rejection.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;

class SupabaseOrder {
  static final _client = Supabase.instance.client;

  /// Order row (including `sales_tax` and `tariff_tax`) plus its item, seller,
  /// buyer and listing, aliased to `item`, `seller`, `buyer` and `product` so
  /// [Order.fromMap] can build the nested models. The listing is null once it
  /// has been removed.
  static const orderDetailsSelect = '''
    *,
    seller:seller_id(${SupabasePlayer.playerSelect}),
    buyer:user_id(${SupabasePlayer.playerSelect}),
    item:market_item_id(*),
    product:product_id(
      id,
      created_at,
      market_item_id,
      name,
      description,
      price,
      quantity,
      valid_market_items:market_item_id(*),
      users:user_id(${SupabasePlayer.playerSelect}),
      is_sell
    )
  ''';

  /// Orders [quantity] items from a listing with the `process_order` RPC,
  /// which works out from the listing who is buying and who is selling.
  ///
  /// It charges the buyer, pays the seller and pays both colony owners their
  /// taxes, or changes nothing. [expectedPrice] is the price of one item the
  /// player was shown; the order is refused if the listing's price differs.
  Future<OrderPlacementResult> placeOrder({
    required int productId,
    required int quantity,
    required double expectedPrice,
  }) async {
    try {
      final orderId = await _processOrderRpc(
        productId: productId,
        quantity: quantity,
        expectedPrice: expectedPrice,
      );
      developer.log('Order $orderId created for product ID: $productId');
      return OrderPlacementResult.placed;
    } catch (e) {
      developer.log('Error ordering from listing $productId: $e');
      final rejection = RpcRejection.fromError(e);
      if (!rejection.isConfirmed) return OrderPlacementResult.unconfirmed;
      return switch (rejection.reason) {
        'own_listing' => OrderPlacementResult.ownListing,
        'listing_removed' => OrderPlacementResult.listingRemoved,
        'price_changed' => OrderPlacementResult.priceChanged,
        'not_enough_left' => OrderPlacementResult.notEnoughLeft,
        'not_enough_items' => OrderPlacementResult.notEnoughItems,
        'insufficient_funds' => OrderPlacementResult.insufficientFunds,
        _ => OrderPlacementResult.failed,
      };
    }
  }

  /// Only used by the deprecated shopping cart; use [placeOrder] instead.
  ///
  /// Places one order per sell listing. Stops at the first order that fails
  /// and returns false; earlier orders stay placed.
  Future<bool> createProductBuyOrder(
    Map<int, int> products, // <productId, quantity>
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      for (final MapEntry(key: productId, value: quantity)
          in products.entries) {
        final orderId = await _processOrderRpc(
          productId: productId,
          quantity: quantity,
        );
        developer.log('Order $orderId created for product ID: $productId');
      }
      return true;
    } catch (e) {
      developer.log('Error creating order: $e');
      return false;
    }
  }

  Future<bool> cancelOrder(int orderId) async {
    return _cancelOrder(orderId);
  }

  /// Cancels an undelivered order: refunds the buyer in full, taxes included,
  /// and takes the money back from the seller and colony owners.
  Future<bool> _cancelOrder(int orderId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }
    try {
      await _refundOrderRpc(orderId);
      developer.log('Order canceled: $orderId');
      return true;
    } catch (e) {
      developer.log('Error canceling order: $e');
      return false;
    }
  }

  /// Moves the order's items from the current player, its seller, to the buyer
  /// and marks it delivered, or changes nothing.
  Future<OrderDeliveryResult> deliverOrder(int orderId) async {
    try {
      await _deliverOrderRpc(orderId);
      return OrderDeliveryResult.delivered;
    } catch (e) {
      developer.log('Error delivering order $orderId: $e');
      final rejection = RpcRejection.fromError(e);
      if (!rejection.isConfirmed) return OrderDeliveryResult.unconfirmed;
      return switch (rejection.reason) {
        'not_enough_items' => OrderDeliveryResult.notEnoughItems,
        'order_closed' => OrderDeliveryResult.orderClosed,
        _ => OrderDeliveryResult.failed,
      };
    }
  }

  /// Orders the current player placed (player is the buyer), or null
  /// if they could not be loaded.
  Future<List<Order>?> getOrdersUserIsBuyer() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;
      return await _getOrders(column: 'user_id', playerRowId: userRowId);
    } catch (e) {
      developer.log('Error fetching orders made by user: $e');
      return null;
    }
  }

  /// Orders the current player has to fulfil (player is the seller),
  /// or null if they could not be loaded.
  Future<List<Order>?> getOrdersUserIsSeller() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;
      return await _getOrders(column: 'seller_id', playerRowId: userRowId);
    } catch (e) {
      developer.log('Error fetching orders made for seller: $e');
      return null;
    }
  }

  /// How many orders the current player still has to deliver, or null if they
  /// could not be counted.
  Future<int?> countOrdersToDeliver() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;
      return await _client
          .from('orders')
          .count()
          .eq('seller_id', userRowId)
          .eq('complete', false);
    } catch (e) {
      developer.log('Error counting orders to deliver: $e');
      return null;
    }
  }

  /// How many of each market item the current player has sold but still has to
  /// deliver, by market item id, or null if they could not be loaded.
  Future<Map<int, int>?> getUndeliveredSaleQuantities() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;
      final response = await _client
          .from('orders')
          .select('market_item_id, quantity')
          .eq('seller_id', userRowId)
          .eq('complete', false)
          .not('received', 'is', true)
          .not('market_item_id', 'is', null);

      final quantities = <int, int>{};
      for (final order in response) {
        final marketItemId = order['market_item_id'] as int;
        final quantity = (order['quantity'] as num).toInt();
        quantities.update(
          marketItemId,
          (total) => total + quantity,
          ifAbsent: () => quantity,
        );
      }
      return quantities;
    } catch (e) {
      developer.log('Error fetching undelivered sales: $e');
      return null;
    }
  }

  Future<List<Order>> _getOrders({
    required String column,
    required int playerRowId,
  }) async {
    final response = await _client
        .from('orders')
        .select(orderDetailsSelect)
        .eq(column, playerRowId)
        .order('created_at', ascending: false);

    return response.map<Order>(Order.fromMap).toList();
  }

  Future<bool?> markOrderAsReceived(int orderId) async {
    try {
      final response =
          await _client
              .from('orders')
              .update({'received': true})
              .eq('id', orderId)
              .select("received")
              .maybeSingle();

      return response?["received"] == true;
    } catch (e) {
      developer.log('Error marking order as received: $e');
      return null;
    }
  }

  Future<bool?> markOrderAsComplete(int orderId) async {
    try {
      final response =
          await _client
              .from('orders')
              .update({'complete': true})
              .eq('id', orderId)
              .select("complete")
              .maybeSingle();

      return response?["complete"] == true;
    } catch (e) {
      developer.log('Error marking order as complete: $e');
      return null;
    }
  }

  // ── Database functions (RPC) ───────────────────────────────────────────────

  /// Calls `process_order`. Returns the new order's id. Without an
  /// [expectedPrice] the price is not checked.
  Future<int?> _processOrderRpc({
    required int productId,
    required int quantity,
    double? expectedPrice,
  }) async {
    final response = await _client.rpc(
      'process_order',
      params: {
        'p_product_id': productId,
        'p_quantity': quantity,
        if (expectedPrice != null) 'p_expected_price': expectedPrice,
      },
    );
    return response as int?;
  }

  /// Calls `deliver_order`, which returns nothing and throws if it failed.
  Future<void> _deliverOrderRpc(int orderId) async {
    await _client.rpc('deliver_order', params: {'p_order_id': orderId});
  }

  /// Calls `refund_order`, which returns nothing and throws if it failed.
  Future<void> _refundOrderRpc(int orderId) async {
    await _client.rpc('refund_order', params: {'p_order_id': orderId});
  }
}
