import 'package:economycraft/classes/economy_range.dart';

/// A row of `company_history`: a colony's figures for one UTC day, recorded
/// just after the day ends.
class ColonyHistoryEntry {
  /// Noon UTC on the day the figures are for.
  final DateTime recordedAt;

  /// Goods sold over the 7 days ending on this day. Already a rolling total,
  /// so it must never be added up across days.
  final double gdp;

  /// Sales tax collected on this day only. Tariffs are not included.
  final double taxRevenue;

  /// What the colony's owner owed on loans, or null if it wasn't recorded.
  final double? ownerDebt;

  /// What every other citizen owed on loans, or null if it wasn't recorded.
  final double? citizenDebt;

  const ColonyHistoryEntry({
    required this.recordedAt,
    required this.gdp,
    required this.taxRevenue,
    this.ownerDebt,
    this.citizenDebt,
  });

  /// The calendar day the figures are for.
  DateTime get day => economyDay(recordedAt);

  factory ColonyHistoryEntry.fromMap(Map<String, dynamic> map) {
    return ColonyHistoryEntry(
      recordedAt: DateTime.parse(map['created_at'].toString()).toLocal(),
      gdp: (map['evaluation'] as num?)?.toDouble() ?? 0,
      taxRevenue: (map['tax_revenue'] as num?)?.toDouble() ?? 0,
      ownerDebt: (map['owner_debt'] as num?)?.toDouble(),
      citizenDebt: (map['citizen_debt'] as num?)?.toDouble(),
    );
  }
}
