import 'package:intl/intl.dart';

/// Formats interest rates the same way everywhere in the app.
///
/// Rates are stored as fractions (0.05 == 5%) and are applied to a loan's
/// principal once per week, so they are always shown as a weekly rate.
abstract final class InterestRateFormat {
  static final _percentFormat = NumberFormat.decimalPercentPattern(
    decimalDigits: 2,
  );

  /// The rate as a percentage without a unit, e.g. "5.00%". Use where the
  /// label already says the rate is weekly.
  static String percent(double rate) => _percentFormat.format(rate);

  /// The rate with its unit, e.g. "5.00% / week".
  static String weekly(double rate) => '${percent(rate)} / week';
}
