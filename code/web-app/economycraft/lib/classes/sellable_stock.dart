import 'dart:math' as math;

/// How many of one item the player can still sell.
class SellableStock {
  /// In the player's inventory. Sold items stay there until delivered.
  final int held;

  /// In sales the player still has to deliver.
  final int sold;

  /// Left on the player's own sell listings. 0 where those don't count.
  final int listed;

  const SellableStock({this.held = 0, this.sold = 0, this.listed = 0});

  int get available => math.max(0, held - sold - listed);

  /// For example "You have 5: 3 already sold, 2 available".
  String get summary {
    if (held <= 0) return 'You have none of this item';
    if (sold == 0 && listed == 0) return 'You have $held available';
    final parts = [
      if (sold > 0) '$sold already sold',
      if (listed > 0) '$listed on your sell listings',
      '$available available',
    ];
    return 'You have $held: ${parts.join(', ')}';
  }
}
