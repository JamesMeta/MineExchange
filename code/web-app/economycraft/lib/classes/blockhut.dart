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
  final double price;

  /// How strongly the hut is recommended; higher sorts first under
  /// "Most relevant". Assigned by hand in the catalogue.
  final int relevance;

  const Blockhut({
    required this.id,
    required this.name,
    required this.minecraftTag,
    required this.avatarUrl,
    required this.price,
    required this.relevance,
  });

  factory Blockhut.fromMap(Map<String, dynamic> map) {
    return Blockhut(
      id: map['id'],
      name: map['name'],
      minecraftTag: map['minecraft_tag'],
      avatarUrl: map['avatar_url'],
      price: (map['price'] as num).toDouble(),
      relevance: map['relevance'] ?? 1,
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
