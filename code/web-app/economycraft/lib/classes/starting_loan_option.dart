/// A single item granted to a player when they pick a starting loan.
class StartingLoanItem {
  final String minecraftTag;
  final int quantity;
  final int marketItemId;

  /// Optional friendly name. When absent, one is derived from [minecraftTag].
  final String? name;

  const StartingLoanItem({
    required this.minecraftTag,
    required this.quantity,
    required this.marketItemId,
    this.name,
  });

  factory StartingLoanItem.fromMap(Map<String, dynamic> map) {
    return StartingLoanItem(
      minecraftTag: map['minecraft_tag'] as String,
      quantity: map['quantity'] as int,
      marketItemId: map['market_item_id'] as int,
      name: map['name'] as String?,
    );
  }

  /// Human readable label, e.g. `minecolonies:blockhuttownhall` -> `Townhall Hut`.
  String get displayName {
    if (name != null) return name!;

    var path = minecraftTag.split(':').last;
    var isHut = false;
    if (path.startsWith('blockhut')) {
      path = path.substring('blockhut'.length);
      isHut = true;
    }
    final words = path
        .split('_')
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1));
    final label = words.join(' ');
    return isHut ? '$label Hut' : label;
  }

  Map<String, dynamic> toMap() {
    return {
      'minecraft_tag': minecraftTag,
      'quantity': quantity,
      'market_item_id': marketItemId,
    };
  }
}

/// Typed view of an entry in the account setup `startingLoans` map.
class StartingLoanOption {
  /// Key in the `startingLoans` map: none, basic, intermediate or advanced.
  final String key;
  final double principal;
  final int durationWeeks;
  final bool fixedRate;
  final List<StartingLoanItem> startingItems;

  const StartingLoanOption({
    required this.key,
    required this.principal,
    required this.durationWeeks,
    required this.fixedRate,
    required this.startingItems,
  });

  factory StartingLoanOption.fromMap(String key, Map<String, dynamic> map) {
    final items =
        (map['startingItems'] as List? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(StartingLoanItem.fromMap)
            .toList();

    return StartingLoanOption(
      key: key,
      principal: (map['principal'] as num).toDouble(),
      durationWeeks: map['durationWeeks'] as int,
      fixedRate: map['fixedRate'] as bool,
      startingItems: items,
    );
  }

  bool get isNoLoan => key == 'none' || principal <= 0;

  String get title {
    if (isNoLoan) return 'No Loan';
    return '${key[0].toUpperCase()}${key.substring(1)} Loan';
  }
}
