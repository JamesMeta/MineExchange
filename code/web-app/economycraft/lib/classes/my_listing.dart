import 'package:economycraft/classes/modals/product.dart';

/// One of the player's own listings, with what is still on order from it.
class MyListing {
  final Product product;

  /// Items in orders that haven't been delivered yet. They are not part of the
  /// listing's quantity, but go back to it if their order is cancelled.
  final int openOrderQuantity;

  const MyListing({required this.product, required this.openOrderQuantity});

  bool get hasNoneLeft => product.quantity <= 0;

  factory MyListing.fromMap(Map<String, dynamic> map) {
    final openOrders = map['open_orders'] as List? ?? const [];
    return MyListing(
      product: Product.fromMap(map),
      openOrderQuantity: openOrders.fold(
        0,
        (total, order) => total + (order['quantity'] as num).toInt(),
      ),
    );
  }
}
