import 'package:economycraft/classes/day_buckets.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';

/// Trade figures added up over any set of entries.
class TradeTotals {
  final double exportValue;
  final int exportQuantity;
  final double importValue;
  final int importQuantity;
  final double salesTaxCollected;
  final double exportTariffs;
  final double importTariffs;

  const TradeTotals({
    this.exportValue = 0,
    this.exportQuantity = 0,
    this.importValue = 0,
    this.importQuantity = 0,
    this.salesTaxCollected = 0,
    this.exportTariffs = 0,
    this.importTariffs = 0,
  });

  factory TradeTotals.of(Iterable<ColonyTradeEntry> entries) {
    return entries.fold(const TradeTotals(), (totals, e) => totals._plus(e));
  }

  /// Positive is a surplus: the colony sold more than it bought.
  double get balance => exportValue - importValue;

  /// Average price per unit sold, or null if none were.
  double? get averageSalePrice =>
      exportQuantity == 0 ? null : exportValue / exportQuantity;

  /// Average price per unit bought, or null if none were.
  double? get averagePurchasePrice =>
      importQuantity == 0 ? null : importValue / importQuantity;

  TradeTotals _plus(ColonyTradeEntry entry) {
    return TradeTotals(
      exportValue: exportValue + entry.exportValue,
      exportQuantity: exportQuantity + entry.exportQuantity,
      importValue: importValue + entry.importValue,
      importQuantity: importQuantity + entry.importQuantity,
      salesTaxCollected: salesTaxCollected + entry.salesTaxCollected,
      exportTariffs: exportTariffs + entry.exportTariffs,
      importTariffs: importTariffs + entry.importTariffs,
    );
  }

  /// One total per bucket, oldest first, with zeros where nothing was traded.
  static List<TradeTotals> perBucket(
    Iterable<ColonyTradeEntry> entries,
    DayBuckets buckets,
  ) {
    final totals = List.filled(buckets.length, const TradeTotals());
    for (final entry in entries) {
      final index = buckets.indexOf(entry.day);
      if (index != null) totals[index] = totals[index]._plus(entry);
    }
    return totals;
  }
}

/// Everything the colony traded of one item.
class TradeItemSummary {
  final int marketItemId;
  final String name;
  final String avatarUrl;
  final List<ColonyTradeEntry> entries;
  final TradeTotals totals;

  TradeItemSummary._(this.entries)
    : marketItemId = entries.first.marketItemId,
      name = entries.first.itemName,
      avatarUrl = entries.first.itemAvatarUrl,
      totals = TradeTotals.of(entries);

  static List<TradeItemSummary> groupByItem(
    Iterable<ColonyTradeEntry> entries,
  ) {
    final byItem = <int, List<ColonyTradeEntry>>{};
    for (final entry in entries) {
      byItem.putIfAbsent(entry.marketItemId, () => []).add(entry);
    }
    return byItem.values.map(TradeItemSummary._).toList();
  }
}

/// Everything the colony traded with one partner.
class TradePartnerSummary {
  final String name;
  final String avatarUrl;
  final TradeTotals totals;

  TradePartnerSummary._(List<ColonyTradeEntry> entries)
    : name =
          entries.first.partnerColonyId == null
              ? 'Players without a colony'
              : entries.first.partnerName ?? 'Unknown colony',
      avatarUrl = entries.first.partnerAvatarUrl,
      totals = TradeTotals.of(entries);

  double get _volume => totals.exportValue + totals.importValue;

  /// Partners with the most trade first.
  static List<TradePartnerSummary> groupByPartner(
    Iterable<ColonyTradeEntry> entries,
  ) {
    final byPartner = <int?, List<ColonyTradeEntry>>{};
    for (final entry in entries) {
      byPartner.putIfAbsent(entry.partnerColonyId, () => []).add(entry);
    }
    return byPartner.values.map(TradePartnerSummary._).toList()
      ..sort((a, b) => b._volume.compareTo(a._volume));
  }
}
