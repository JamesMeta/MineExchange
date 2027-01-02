import 'package:economycraft/services/modules/supabase_player.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_delivery_result.dart';
import 'package:economycraft/services/rpc_rejection.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;

class SupabaseOrder {
  static final _client = Supabase.instance.client;

  /// Order row (including `sales_tax` and `tariff_tax`) plus its product,
  /// seller and buyer, aliased to `product`, `seller` and `buyer` so
  /// [Order.fromMap] can build the nested [Product] and [Player]s.
  static const orderDetailsSelect = '''
    *,
    seller:seller_id(${SupabasePlayer.playerSelect}),
    buyer:user_id(${SupabasePlayer.playerSelect}),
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

  /// Buys from sell listings: the current player is the buyer.
  Future<bool> createProductBuyOrder(
    Map<int, int> products, // <productId, quantity>
  ) async {
    return _processOrders(products);
  }

  /// Sells to buy listings: the current player is the seller.
  Future<bool> createProductSellOrder(
    Map<int, int> products, // <productId, quantity>
  ) async {
    return _processOrders(products);
  }

  /// Places one order per listing with the `process_order` RPC, which works
  /// out from the listing who is buying and who is selling.
  ///
  /// Each order is its own transaction: it charges the buyer, pays the seller
  /// and pays both colony owners their taxes, or changes nothing. Stops at the
  /// first order that fails and returns false; earlier orders stay placed.
  Future<bool> _processOrders(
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

  /// Calls `process_order`. Returns the new order's id.
  Future<int?> _processOrderRpc({
    required int productId,
    required int quantity,
  }) async {
    final response = await _client.rpc(
      'process_order',
      params: {'p_product_id': productId, 'p_quantity': quantity},
    );
    return response as int?;
  }

  /// Calls `deliver_order`, which returns nothing and throws if it failed.
  Future<void> _deliverOrderRpc(int orderId) async {
    // TODO: Run schema/functions/atomic_actions.sql in Supabase before this
    // version is deployed. Until then deliveries fail.
    await _client.rpc('deliver_order', params: {'p_order_id': orderId});
  }

  /// Calls `refund_order`, which returns nothing and throws if it failed.
  Future<void> _refundOrderRpc(int orderId) async {
    await _client.rpc('refund_order', params: {'p_order_id': orderId});
  }
}
