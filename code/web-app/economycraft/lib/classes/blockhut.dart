/// A MineColonies blockhut a colony owner can buy from the Buildings tab.
///
/// A hut is a `valid_market_items` row with a `hut_price`, so a bought hut
/// lands in the buyer's inventory like any other market item.
class Blockhut {
  final int id;
  final String name;
  final String minecraftTag;
  final String avatarUrl;

  /// The hut's price in the database, before inflation.
  final double basePrice;

  /// What the hut costs today: [basePrice] times the economy's cost
  /// multiplier. Equal to [basePrice] until [withCostMultiplier] is applied.
  final double price;

  /// How strongly the hut is recommended; higher sorts first under
  /// "Most relevant". Assigned by hand in the database.
  final int relevance;

  const Blockhut({
    required this.id,
    required this.name,
    required this.minecraftTag,
    required this.avatarUrl,
    required this.basePrice,
    required this.relevance,
    double? price,
  }) : price = price ?? basePrice;

  factory Blockhut.fromMap(Map<String, dynamic> map) {
    return Blockhut(
      id: map['id'],
      name: map['name'],
      minecraftTag: map['minecraft_tag'],
      avatarUrl: map['avatar_url'],
      basePrice: (map['hut_price'] as num).toDouble(),
      relevance: map['hut_relevance'] ?? 1,
    );
  }

  /// This hut priced for today's economy: [basePrice] × [costMultiplier]
  /// (the inflation tracker from `economy_metrics`).
  Blockhut withCostMultiplier(double costMultiplier) {
    return Blockhut(
      id: id,
      name: name,
      minecraftTag: minecraftTag,
      avatarUrl: avatarUrl,
      basePrice: basePrice,
      relevance: relevance,
      price: basePrice * costMultiplier,
    );
  }
}
