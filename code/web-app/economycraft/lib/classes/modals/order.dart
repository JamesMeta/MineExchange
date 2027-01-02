import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/classes/modals/product.dart';

class Order {
  final int id;
  final int productId;
  final int userId;
  final int sellerId;
  final int quantity;

  /// What the seller receives, before tax.
  final double payment;

  /// Sales tax on the whole order, in dollars. 0 for orders placed before tax
  /// was tracked.
  final double salesTax;

  /// Import tariff on the whole order, in dollars. 0 when no tariff applied.
  final double tariffTax;
  final DateTime orderTimeout;
  final DateTime createdAt;
  bool complete;
  bool received;

  /// What was ordered. Saved on the order, so it stays right when the listing
  /// is edited or removed.
  final MarketItem marketItem;

  /// The listing as it is now. Null once it has been removed.
  Product? product;
  Player? seller;
  Player? buyer;

  Order({
    required this.id,
    required this.productId,

    required this.userId,
    required this.sellerId,
    required this.quantity,
    required this.payment,
    required this.salesTax,
    required this.tariffTax,

    required this.orderTimeout,
    required this.createdAt,
    required this.complete,
    required this.received,
    this.marketItem = const MarketItem.unknown(),
    this.product,
    this.seller,
    this.buyer,
  });

  /// What the buyer pays: the payment plus both taxes.
  double get totalPayment => payment + salesTax + tariffTax;

  /// The listing's title, or null if it was removed or is only the item's name.
  String? get listingTitle {
    final title = product?.name;
    return title == marketItem.name ? null : title;
  }

  bool get hasTaxes => salesTax > 0 || tariffTax > 0;

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id:
          map['id'] is int
              ? map['id'] as int
              : int.tryParse(map['id'].toString()) ?? 0,
      productId:
          map['product_id'] is int
              ? map['product_id'] as int
              : int.tryParse(map['product_id'].toString()) ?? 0,
      userId:
          map['user_id'] is int
              ? map['user_id'] as int
              : int.tryParse(map['user_id'].toString()) ?? 0,
      quantity:
          map['quantity'] is int
              ? map['quantity'] as int
              : int.tryParse(map['quantity'].toString()) ?? 0,
      payment:
          map['payment'] is num
              ? (map['payment'] as num).toDouble()
              : double.tryParse(map['payment'].toString()) ?? 0.0,
      salesTax:
          map['sales_tax'] is num
              ? (map['sales_tax'] as num).toDouble()
              : double.tryParse(map['sales_tax'].toString()) ?? 0.0,
      tariffTax:
          map['tariff_tax'] is num
              ? (map['tariff_tax'] as num).toDouble()
              : double.tryParse(map['tariff_tax'].toString()) ?? 0.0,

      orderTimeout: DateTime.parse(
        map['order_timeout']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      createdAt: DateTime.parse(
        map['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      ),
      complete:
          map['complete'] is bool
              ? map['complete'] as bool
              : (map['complete']?.toString().toLowerCase() == 'true'),
      received:
          map['received'] is bool
              ? map['received'] as bool
              : (map['received']?.toString().toLowerCase() == 'true'),
      marketItem: MarketItem.fromMap(map['item'] as Map<String, dynamic>?),
      product:
          map['product'] is Map<String, dynamic>
              ? Product.fromMap(map['product'] as Map<String, dynamic>)
              : null,
      sellerId:
          map['seller_id'] is int
              ? map['seller_id'] as int
              : int.tryParse(map['seller_id'].toString()) ?? 0,
      seller:
          map['seller'] is Map<String, dynamic>
              ? Player.fromMap(map['seller'] as Map<String, dynamic>)
              : null,
      buyer:
          map['buyer'] is Map<String, dynamic>
              ? Player.fromMap(map['buyer'] as Map<String, dynamic>)
              : null,
    );
  }
}
