import 'dart:convert';

import 'package:flutter/services.dart';

/// A MineColonies blockhut a colony owner can buy from the Buildings tab.
///
/// The catalogue is hardcoded in `assets/data/blockhuts.json` because these
/// rows never change. [id] is the hut's `valid_market_items` row id, so a
/// bought hut lands in the buyer's inventory like any other market item.
class Blockhut {
  static const String _catalogAssetPath = 'assets/data/blockhuts.json';

  final int id;
  final String name;
  final String minecraftTag;
  final String avatarUrl;

  /// The hut's price in the catalogue, before inflation.
  final double basePrice;

  /// What the hut costs today: [basePrice] times the economy's cost
  /// multiplier. Equal to [basePrice] until [withCostMultiplier] is applied.
  final double price;

  /// How strongly the hut is recommended; higher sorts first under
  /// "Most relevant". Assigned by hand in the catalogue.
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
      basePrice: (map['price'] as num).toDouble(),
      relevance: map['relevance'] ?? 1,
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

  /// Every blockhut in the catalogue, sorted by name.
  static Future<List<Blockhut>> loadCatalog() async {
    final json = await rootBundle.loadString(_catalogAssetPath);
    final rows = jsonDecode(json) as List<dynamic>;
    return rows
        .map((row) => Blockhut.fromMap(row as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }
}
