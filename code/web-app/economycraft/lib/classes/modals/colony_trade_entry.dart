/// One entry of `get_colony_trade`: what a colony traded of one item, with
/// one partner colony, on one day. Only orders the buyer has received count,
/// and trades inside the colony are left out.
///
/// Values are before tax and tariffs.
class ColonyTradeEntry {
  final DateTime day;
  final int marketItemId;
  final String itemName;
  final String itemAvatarUrl;

  /// The other colony, or null for players who belong to no colony.
  final int? partnerColonyId;
  final String? partnerName;
  final String partnerAvatarUrl;

  final double exportValue;
  final int exportQuantity;
  final double importValue;
  final int importQuantity;

  /// Sales tax this colony collected on its exports.
  final double salesTaxCollected;

  /// Tariffs the partner charged on this colony's exports.
  final double exportTariffs;

  /// Tariffs this colony collected on its imports.
  final double importTariffs;

  const ColonyTradeEntry({
    required this.day,
    required this.marketItemId,
    required this.itemName,
    this.itemAvatarUrl = '',
    this.partnerColonyId,
    this.partnerName,
    this.partnerAvatarUrl = '',
    this.exportValue = 0,
    this.exportQuantity = 0,
    this.importValue = 0,
    this.importQuantity = 0,
    this.salesTaxCollected = 0,
    this.exportTariffs = 0,
    this.importTariffs = 0,
  });

  factory ColonyTradeEntry.fromMap(Map<String, dynamic> map) {
    return ColonyTradeEntry(
      // 'yyyy-MM-dd', so this parses to midnight on that calendar day.
      day: DateTime.parse(map['trade_date'].toString()),
      marketItemId: (map['market_item_id'] as num?)?.toInt() ?? 0,
      itemName: map['item_name']?.toString() ?? 'Unknown item',
      itemAvatarUrl: map['item_avatar_url']?.toString() ?? '',
      partnerColonyId: (map['partner_company_id'] as num?)?.toInt(),
      partnerName: map['partner_name']?.toString(),
      partnerAvatarUrl: map['partner_avatar_url']?.toString() ?? '',
      exportValue: _toDouble(map['export_value']),
      exportQuantity: (map['export_quantity'] as num?)?.toInt() ?? 0,
      importValue: _toDouble(map['import_value']),
      importQuantity: (map['import_quantity'] as num?)?.toInt() ?? 0,
      salesTaxCollected: _toDouble(map['sales_tax_collected']),
      exportTariffs: _toDouble(map['export_tariffs']),
      importTariffs: _toDouble(map['import_tariffs']),
    );
  }

  static double _toDouble(Object? value) => (value as num?)?.toDouble() ?? 0;
}
