import 'package:economycraft/classes/colony_trade_summary.dart';
import 'package:economycraft/classes/day_buckets.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';

/// What the colony's government earned: sales tax from its history and
/// tariffs from its imports.
///
/// Covers finished days only. Today's sales tax isn't recorded until the day
/// ends, so counting today's tariffs would make the split misleading.
class ColonyRevenueSummary {
  final DayBuckets buckets;

  /// One amount per bucket.
  final List<double> salesTax;
  final List<double> tariffs;

  const ColonyRevenueSummary._(this.buckets, this.salesTax, this.tariffs);

  factory ColonyRevenueSummary.from({
    required EconomyRange range,
    required List<ColonyHistoryEntry> history,
    required List<ColonyTradeEntry> trade,
  }) {
    final today = economyToday();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final buckets = DayBuckets.forRange(
      range,
      dataDays: [
        for (final entry in history) entry.day,
        for (final entry in trade) entry.day,
      ],
      lastDay: yesterday,
    );

    final salesTax = List.filled(buckets.length, 0.0);
    for (final entry in history) {
      final index = buckets.indexOf(entry.day);
      if (index != null) salesTax[index] += entry.taxRevenue;
    }
    final tariffs = [
      for (final totals in TradeTotals.perBucket(trade, buckets))
        totals.importTariffs,
    ];
    return ColonyRevenueSummary._(buckets, salesTax, tariffs);
  }

  double get totalSalesTax => salesTax.fold(0, (total, tax) => total + tax);
  double get totalTariffs => tariffs.fold(0, (total, tax) => total + tax);
  double get total => totalSalesTax + totalTariffs;
}
