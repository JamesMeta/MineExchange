import 'dart:math';

/// The loan maths used everywhere in the app.
///
/// Interest is added to the principal once a week, and every weekly payment is
/// the same size, so the last one brings the principal to exactly 0.
///
/// Keep in step with `loan_weekly_payment` in schema/functions/create_loan.sql,
/// which uses the same formula to enforce the borrowing limit.
abstract final class LoanCalculator {
  /// Added to the weekly interest rate of a fixed rate loan.
  static const double fixedRatePremium = 0.02;

  static const int maxDurationWeeks = 12;

  /// The payment that clears [principal] in [weeks] equal payments, rounded up
  /// to a whole cent so paying it is always enough. All of the principal if no
  /// weeks are left.
  static double weeklyPayment({
    required double principal,
    required double weeklyRate,
    required int weeks,
  }) {
    if (principal <= 0) return 0;
    if (weeks <= 0) return _roundUpToCent(principal);
    return _roundUpToCent(principal * _paymentFraction(weeklyRate, weeks));
  }

  /// The largest principal that [payment] a week clears in [weeks] weeks,
  /// rounded down to a whole cent.
  static double maxPrincipal({
    required double payment,
    required double weeklyRate,
    required int weeks,
  }) {
    if (payment <= 0 || weeks <= 0) return 0;
    final principal = payment / _paymentFraction(weeklyRate, weeks);
    return (principal * 100 + _roundingError).floorToDouble() / 100;
  }

  /// [amount] rounded down to its first two digits, such as 3,100 for 3,172.30,
  /// but never to less than a whole dollar.
  static double roundAmountBelow(double amount) {
    var step = 1.0;
    while (amount / step >= 100) {
      step *= 10;
    }
    return (amount / step).floorToDouble() * step;
  }

  /// The principal left after each weekly payment, starting with [principal]
  /// itself and ending at 0.
  static List<double> remainingPrincipals({
    required double principal,
    required double weeklyRate,
    required int weeks,
  }) {
    final payment = weeklyPayment(
      principal: principal,
      weeklyRate: weeklyRate,
      weeks: weeks,
    );

    final remaining = [principal];
    for (int week = 1; week <= weeks; week++) {
      final afterPayment = remaining.last * (1 + weeklyRate) - payment;
      remaining.add(week == weeks ? 0 : max(0, afterPayment));
    }
    return remaining;
  }

  /// Weekly payment per dollar of principal: r / (1 - (1 + r)^-weeks).
  static double _paymentFraction(double weeklyRate, int weeks) {
    if (weeklyRate == 0) return 1 / weeks;
    return weeklyRate / (1 - pow(1 + weeklyRate, -weeks));
  }

  /// Stops floating point noise from moving an exact amount by a cent.
  static const double _roundingError = 1e-6;

  static double _roundUpToCent(double amount) =>
      (amount * 100 - _roundingError).ceilToDouble() / 100;
}
