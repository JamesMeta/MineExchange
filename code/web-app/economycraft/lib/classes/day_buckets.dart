import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/economy_range.dart';

/// Splits a run of calendar days into the columns of a chart: one per day,
/// or one per week when there are too many days to read.
///
/// Weeks are counted back from [lastDay], so the newest one is always whole
/// and only the oldest can be shorter.
class DayBuckets {
  static const int _maxDailyBuckets = 45;

  final DateTime firstDay;

  /// The last day covered, included.
  final DateTime lastDay;

  const DayBuckets({required this.firstDay, required this.lastDay});

  /// Covers [range] up to [lastDay]. With [EconomyRange.all] it starts on the
  /// earliest of [dataDays] instead.
  factory DayBuckets.forRange(
    EconomyRange range, {
    required Iterable<DateTime> dataDays,
    required DateTime lastDay,
  }) {
    final firstDay =
        range.startDay ??
        dataDays.fold<DateTime>(
          lastDay,
          (earliest, day) => day.isBefore(earliest) ? day : earliest,
        );
    return DayBuckets(firstDay: firstDay, lastDay: lastDay);
  }

  int get _dayCount => _daysBetween(firstDay, lastDay) + 1;

  bool get isWeekly => _dayCount > _maxDailyBuckets;

  int get _daysPerBucket => isWeekly ? 7 : 1;

  int get length => _dayCount <= 0 ? 0 : (_dayCount / _daysPerBucket).ceil();

  /// The bucket [day] belongs to, or null if it is outside the range.
  int? indexOf(DateTime day) {
    final daysFromEnd = _daysBetween(day, lastDay);
    if (daysFromEnd < 0 || daysFromEnd >= _dayCount) return null;
    return length - 1 - daysFromEnd ~/ _daysPerBucket;
  }

  /// The last day of bucket [index], where its column is drawn.
  DateTime endOf(int index) {
    return _addDays(lastDay, -(length - 1 - index) * _daysPerBucket);
  }

  /// 'Dec 27', or 'Dec 21 – Dec 27' for a week.
  String labelOf(int index) {
    final end = endOf(index);
    if (!isWeekly) return formatShortDate(end);
    final weekStart = _addDays(end, 1 - _daysPerBucket);
    final start = weekStart.isBefore(firstDay) ? firstDay : weekStart;
    return '${formatShortDate(start)} – ${formatShortDate(end)}';
  }

  /// Chart edges that leave half a column of room on either side.
  DateTime get axisStart =>
      endOf(0).subtract(Duration(hours: 12 * _daysPerBucket));
  DateTime get axisEnd => lastDay.add(Duration(hours: 12 * _daysPerBucket));

  static DateTime _addDays(DateTime day, int days) {
    return DateTime(day.year, day.month, day.day + days);
  }

  /// Compared in UTC so a daylight saving change doesn't lose an hour.
  static int _daysBetween(DateTime from, DateTime to) {
    return DateTime.utc(
      to.year,
      to.month,
      to.day,
    ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
  }
}
