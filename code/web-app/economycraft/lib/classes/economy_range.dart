/// The date range every chart on the Economy tab covers.
enum EconomyRange {
  week('7D', 'last 7 days', 7),
  month('30D', 'last 30 days', 30),
  quarter('90D', 'last 90 days', 90),
  all('All', 'all time', null);

  final String label;

  /// Used in sentences and captions.
  final String description;

  /// Days before today the range goes back, or null for everything.
  final int? days;

  const EconomyRange(this.label, this.description, this.days);

  /// The first day in the range, or null for everything.
  DateTime? get startDay {
    final days = this.days;
    if (days == null) return null;
    final today = economyToday();
    return DateTime(today.year, today.month, today.day - days);
  }
}

/// The calendar day [moment] falls on in UTC, which is how the database
/// dates history and orders. Returned as a local midnight because the charts
/// show times in the browser's timezone.
DateTime economyDay(DateTime moment) {
  final utc = moment.toUtc();
  return DateTime(utc.year, utc.month, utc.day);
}

DateTime economyToday() => economyDay(DateTime.now());

/// The moment [day] begins in UTC, for filtering timestamp columns.
DateTime economyDayStartUtc(DateTime day) {
  return DateTime.utc(day.year, day.month, day.day);
}
