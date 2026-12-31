class MarketItem {
  static const String unknownName = 'Unknown item';

  /// 0 when the row it belongs to has no item.
  final int id;
  final String createdAt;
  final String name;
  final String minecraftTag;
  final String avatarUrl;

  MarketItem({
    required this.id,
    required this.createdAt,
    required this.name,
    required this.minecraftTag,
    required this.avatarUrl,
  });

  /// Stands in for the item of a listing or inventory row that has none.
  const MarketItem.unknown()
    : id = 0,
      createdAt = '',
      name = unknownName,
      minecraftTag = '',
      avatarUrl = '';

  /// Never match two unknown items by [id]: they may be different items.
  bool get isUnknown => id == 0;

  /// [map] is null when the row's `market_item_id` is null.
  factory MarketItem.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const MarketItem.unknown();

    final name = map['name']?.toString().trim() ?? '';
    return MarketItem(
      id: map['id'],
      createdAt: map['created_at'],
      name: name.isEmpty ? unknownName : name,
      minecraftTag: map['minecraft_tag'] ?? '',
      avatarUrl: map['avatar_url'] ?? '',
    );
  }
}
