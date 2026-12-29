import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/price_vs_time.dart';

/// Adds up every colony's GDP for each day, oldest first. [histories] holds
/// one list per colony.
///
/// Each day's GDP already covers the 7 days before it, so days are only ever
/// added across colonies, never to each other.
List<PriceVsTime> combineGdpByDay(
  Iterable<List<ColonyHistoryEntry>> histories,
) {
  final gdpByDay = <DateTime, PriceVsTime>{};
  for (final entry in histories.expand((history) => history)) {
    gdpByDay.update(
      entry.day,
      (total) => PriceVsTime(time: total.time, price: total.price + entry.gdp),
      ifAbsent: () => PriceVsTime(time: entry.recordedAt, price: entry.gdp),
    );
  }
  return gdpByDay.values.toList()..sort((a, b) => a.time.compareTo(b.time));
}
