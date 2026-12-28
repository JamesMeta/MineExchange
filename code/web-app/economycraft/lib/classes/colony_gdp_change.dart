import 'package:economycraft/classes/modals/colony_history_entry.dart';

/// How a colony's GDP compares with a week earlier.
class ColonyGdpChange {
  /// How far back history must be loaded to work out the change.
  static const int historyDays = 14;

  /// How much older than a week the comparison may be when a day is missing.
  static const int _toleranceDays = 3;

  final double current;
  final double previous;

  const ColonyGdpChange({required this.current, required this.previous});

  double get amount => current - previous;

  /// The change as a fraction, or null when there was no GDP to compare with.
  double? get fraction => previous == 0 ? null : amount / previous;

  /// Compares the newest entry with the one a week before it. Null if the
  /// colony doesn't have a week of history yet.
  static ColonyGdpChange? fromHistory(List<ColonyHistoryEntry> history) {
    if (history.isEmpty) return null;
    final newestFirst = [...history]
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    final latest = newestFirst.first;

    for (final entry in newestFirst) {
      final daysEarlier =
          latest.recordedAt.toUtc().difference(entry.recordedAt.toUtc()).inDays;
      if (daysEarlier > 7 + _toleranceDays) return null;
      if (daysEarlier >= 7) {
        return ColonyGdpChange(current: latest.gdp, previous: entry.gdp);
      }
    }
    return null;
  }
}
