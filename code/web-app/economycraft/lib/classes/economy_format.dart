import 'package:intl/intl.dart';

final _wholeCurrency = NumberFormat.currency(symbol: '\$', decimalDigits: 0);
final _compactNumber = NumberFormat.compact();
final _percent = NumberFormat.decimalPercentPattern(decimalDigits: 1);
final _shortDate = DateFormat('MMM d');

/// $12,346, for tiles, tables and tooltips.
String formatWholeCurrency(double amount) => _wholeCurrency.format(amount);

/// $12.3K, for chart axes.
///
/// Chart axes work out their gridlines by adding fractions, so zero can
/// arrive as a tiny number like -0.0000000000004.
String formatCompactCurrency(double amount) {
  if (amount.abs() < 0.001) return '\$0';
  final sign = amount < 0 ? '-' : '';
  return '$sign\$${_compactNumber.format(amount.abs())}';
}

/// $12,346 with a + in front of gains, for balances.
String formatSignedCurrency(double amount) {
  final formatted = formatWholeCurrency(amount);
  return amount > 0 ? '+$formatted' : formatted;
}

/// A fraction as a percentage: 0.05 is 5.0%.
String formatRatePercent(double rate) => _percent.format(rate);

/// Dec 27.
String formatShortDate(DateTime date) => _shortDate.format(date);
