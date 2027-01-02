import 'package:economycraft/classes/listing_update_result.dart';
import 'package:economycraft/classes/my_listing.dart';
import 'package:economycraft/services/modules/supabase_player.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:economycraft/classes/modals/product.dart';

class SupabaseProduct {
  static final _client = Supabase.instance.client;

  //TODO
  // Migrate the following method to use MarketItem instead of individual fields
  Future<void> addProductToCompany(
    int companyId,
    String name,
    String description,
    double price,
    int quantity,
    String minecraftTag,
    String avatarUrl,
  ) async {
    try {
      await _client.from('products').insert({
        'company_id': companyId,
        'name': name,
        'description': description,
        'price': price,
        'quantity': quantity,
        'minecraft_tag': minecraftTag,
        'avatar_url': avatarUrl,
      });
    } catch (e) {
      developer.log('Error adding product to company: $e');
    }
  }

  /// Saves the current player's changes to one of their listings. Its item and
  /// type can't be changed.
  ///
  /// [expectedQuantity] is the quantity the player was shown. If it differs by
  /// now, someone ordered from the listing and nothing is saved, so their order
  /// isn't added back to the stock.
  Future<ListingUpdateResult> updateProduct({
    required int productId,
    required String name,
    required String description,
    required double price,
    required int quantity,
    required int expectedQuantity,
  }) async {
    try {
      final playerId = await SupabaseHelper.player.getPlayerId();
      if (playerId == 0) return ListingUpdateResult.failed;

      final response = await _client
          .from('products')
          .update({
            'name': name,
            'description': description,
            'price': price,
            'quantity': quantity,
          })
          .eq('id', productId)
          .eq('user_id', playerId)
          .eq('quantity', expectedQuantity)
          .select('id');
      if (response.isNotEmpty) return ListingUpdateResult.saved;

      // Nothing matched: tell a changed listing from a refused update
      final current = await getProductById(productId);
      return current?.quantity == expectedQuantity
          ? ListingUpdateResult.failed
          : ListingUpdateResult.listingChanged;
    } catch (e) {
      developer.log('Error updating product: $e');
      return ListingUpdateResult.failed;
    }
  }

  /// Removes one of the current player's listings. Orders already placed on it
  /// stay. Returns whether it was removed.
  Future<bool> deleteProduct(int productId) async {
    try {
      final playerId = await SupabaseHelper.player.getPlayerId();
      if (playerId == 0) return false;

      final response = await _client
          .from('products')
          .delete()
          .eq('id', productId)
          .eq('user_id', playerId)
          .select('id');
      return response.isNotEmpty;
    } catch (e) {
      developer.log('Error deleting product: $e');
      return false;
    }
  }

  /// The current player's listings, sold-out ones included, newest first, or
  /// null if they could not be loaded.
  Future<List<MyListing>?> getMyListings() async {
    try {
      final playerId = await SupabaseHelper.player.getPlayerId();
      if (playerId == 0) return null;

      final response = await _client
          .from('products')
          .select(
            '*, valid_market_items:market_item_id(*), '
            'users:user_id(${SupabasePlayer.playerSelect}), '
            'open_orders:orders!product_id(quantity)',
          )
          .eq('user_id', playerId)
          // Only filters the nested orders, not the listings
          .eq('open_orders.complete', false)
          .order('created_at', ascending: false);
      return response.map(MyListing.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching the player\'s listings: $e');
      return null;
    }
  }

  Future<List<Product>> getProductsByCompanyId(int companyId) async {
    try {
      final response = await _client
          .from('products')
          .select(
            '*, valid_market_items:market_item_id(*), users:user_id(${SupabasePlayer.playerSelect})',
          )
          .eq('company_id', companyId)
          .order('price', ascending: true);
      if (response.isEmpty) {
        return [];
      }
      return response.map(Product.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching products by company ID: $e');
      return [];
    }
  }

  /// Every listing, newest first, or null if they could not be loaded.
  Future<List<Product>?> getAllProducts() async {
    try {
      final response = await _client
          .from('products')
          .select(
            '*, valid_market_items:market_item_id(*), users:user_id(${SupabasePlayer.playerSelect})',
          )
          .order('created_at', ascending: false);
      if (response.isEmpty) {
        return [];
      }
      return response.map(Product.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching all products: $e');
      return null;
    }
  }

  /// The lowest price the item is for sale at, where `price` is null if nobody
  /// is selling it. Null if it could not be loaded.
  Future<({double? price})?> getLowestSellPrice(int marketItemId) async {
    try {
      final response = await _client
          .from('products')
          .select('price')
          .eq('market_item_id', marketItemId)
          .eq('is_sell', true)
          .gt('quantity', 0)
          .not('user_id', 'is', null)
          .order('price', ascending: true)
          .limit(1);
      if (response.isEmpty) return (price: null);
      return (price: (response.first['price'] as num).toDouble());
    } catch (e) {
      developer.log('Error fetching the lowest price: $e');
      return null;
    }
  }

  Future<Product?> getProductById(int productId) async {
    try {
      final response =
          await _client
              .from('products')
              .select(
                '*, valid_market_items:market_item_id(*), users:user_id(${SupabasePlayer.playerSelect})',
              )
              .eq('id', productId)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return null;
      }
      return Product.fromMap(response);
    } catch (e) {
      developer.log('Error fetching product by ID: $e');
      return null;
    }
  }

  Future<double> getProductPrice(int productId) async {
    try {
      final response =
          await _client
              .from('products')
              .select('price')
              .eq('id', productId)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return 0.0;
      }
      return response['price'];
    } catch (e) {
      developer.log('Error fetching product price: $e');
      return 0.0;
    }
  }

  Future<void> subtractProductQuantity(
    int productId,
    int orderedQuantity,
  ) async {
    try {
      final product = await getProductById(productId);
      if (product == null) {
        developer.log('Error: Product not found');
        return;
      }
      final newQuantity = product.quantity - orderedQuantity;
      if (newQuantity < 0) {
        developer.log('Error: Insufficient product quantity');
        return;
      }
      await _client
          .from('products')
          .update({'quantity': newQuantity})
          .eq('id', productId);
    } catch (e) {
      developer.log('Error subtracting product quantity: $e');
    }
  }

  Future<bool> isProductOwner(int productId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      return await _userOwnsProductCompanyRpc(
        productId: productId,
        userUuid: user.id,
      );
    } catch (e) {
      developer.log('Error checking product ownership: $e');
      return false;
    }
  }

  Future<bool?> addProductToMarket({
    required String name,
    required String description,
    required double price,
    required int quantity,
    required int marketItemId,
    required bool isSell,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    final playerId = await SupabaseHelper.player.getPlayerId();

    try {
      final response =
          await _client
              .from('products')
              .insert({
                'name': name,
                'description': description,
                'price': price,
                'quantity': quantity,
                'market_item_id': marketItemId,
                'is_sell': isSell,
                'user_id': playerId,
              })
              .select('id')
              .single();

      if (response == null || response['id'] == null) {
        developer.log('Error adding product to market: No ID returned');
        return false;
      }
      return true;
    } catch (e) {
      developer.log('Error adding product to market: $e');
      return false;
    }
  }

  Future<List<Product>?> getNonMarketItems() async {
    try {
      final response = await _client
          .from("valid_market_items")
          .select()
          .eq("ai_buys", false);

      return response.map((item) => Product.fromMap(item)).toList();
    } catch (e) {
      developer.log('Error getting non market items: $e');
      return null;
    }
  }

  // ── Database functions (RPC) ───────────────────────────────────────────────

  /// Calls `user_owns_product_company`, which returns null, not false, when
  /// the user is not the owner.
  Future<bool> _userOwnsProductCompanyRpc({
    required int productId,
    required String userUuid,
  }) async {
    final response = await _client.rpc(
      'user_owns_product_company',
      params: {'product_id': productId, 'user_uuid': userUuid},
    );
    return (response as bool?) ?? false;
  }
}
