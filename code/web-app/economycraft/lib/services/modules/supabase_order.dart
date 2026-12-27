import 'package:economycraft/services/modules/supabase_player.dart';
import 'package:economycraft/classes/modals/order.dart';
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

  // TODO: Connect backend - replace the `create_order_player` call here and the
  // `create_product_sell_order` call below with the `process_order` RPC
  // (schema/functions/order_payments.sql), params
  // {'p_product_id': productId, 'p_quantity': quantity}. It handles both kinds
  // of listing, charges and pays out both taxes, returns the new order's id
  // and throws if the order can't be placed.
  Future<bool> createProductBuyOrder(
    Map<int, int> products, // <productId, quantity>
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      for (var product in products.entries) {
        final productId = product.key;
        final quantity = product.value;

        await _client.rpc(
          'create_order_player',
          params: {
            'input_user_uuid': user.id,
            'input_product_id': productId,
            'input_quantity': quantity,
            'input_delivery_address':
                "NONE", // Deprecated, but still required by the RPC function
          },
        );
        developer.log('Order created for product ID: $productId');
      }
      return true;
    } catch (e) {
      developer.log('Error creating order: $e');
      return false;
    }
  }

  Future<bool> createProductSellOrder(
    Map<int, int> products, // <productId, quantity>
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();

      for (var product in products.entries) {
        final productId = product.key;
        final quantity = product.value;

        await _client.rpc(
          'create_product_sell_order',
          params: {
            'input_user_id': userRowId,
            'input_product_id': productId,
            'input_quantity': quantity,
          },
        );
        developer.log('Order created for product ID: $productId');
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

  // TODO: Connect backend - replace `cancel_order` with the `refund_order` RPC,
  // params {'p_order_id': orderId}. Switch it together with `process_order`,
  // or cancelled orders won't have their taxes refunded.
  Future<bool> _cancelOrder(int orderId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }
    try {
      await _client.rpc('cancel_order', params: {'order_row_id': orderId});
      developer.log('Order canceled: $orderId');
      return true;
    } catch (e) {
      developer.log('Error canceling order: $e');
      return false;
    }
  }

  /// Orders the current player placed (player is the buyer).
  Future<List<Order>> getOrdersUserIsBuyer() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      return await _getOrders(column: 'user_id', playerRowId: userRowId);
    } catch (e) {
      developer.log('Error fetching orders made by user: $e');
      return [];
    }
  }

  /// Orders the current player has to fulfil (player is the seller).
  Future<List<Order>> getOrdersUserIsSeller() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      return await _getOrders(column: 'seller_id', playerRowId: userRowId);
    } catch (e) {
      developer.log('Error fetching orders made for seller: $e');
      return [];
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
}
