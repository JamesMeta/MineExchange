import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/modals/player.dart';

class Product {
  final int id;

  //TODO
  // Make final
  String name;
  String description;
  double price;
  int quantity;
  String createdAt;
  MarketItem marketItem;
  Player player;
  bool isSell; // Indicates if the product is being sold or bought
  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.quantity,
    required this.createdAt,
    required this.marketItem,
    required this.player,
    required this.isSell,
  });

  /// False when the listing's owner could not be recovered.
  bool get hasOwner => player.id != 0;

  /// Nothing left to buy from it, or to sell to it.
  bool get isSoldOut => quantity <= 0;

  /// An order needs someone to trade with and an item to deliver.
  bool get canBeOrdered => hasOwner && !marketItem.isUnknown;

  /// A listing without a name is shown under its item's name. One without an
  /// owner or item gets a placeholder; see [canBeOrdered].
  factory Product.fromMap(Map<String, dynamic> map) {
    final marketItem = MarketItem.fromMap(map['valid_market_items']);
    final name = map['name']?.toString().trim() ?? '';
    return Product(
      id: map['id'],
      name: name.isEmpty ? marketItem.name : name,
      description: map['description'] ?? '',
      price: (map['price'] as num).toDouble(),
      quantity: map['quantity'],
      createdAt: map['created_at'],
      marketItem: marketItem,
      player: Player.fromMap(map['users'] ?? const {}),
      isSell: map['is_sell'] ?? false,
    );
  }
}
