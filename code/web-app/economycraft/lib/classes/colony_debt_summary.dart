import 'package:economycraft/classes/modals/loan.dart';

/// A group of loans added up. Paid-off loans are left out.
class ColonyDebtSummary {
  final double principal;
  final int loanCount;

  /// Interest the loans add each week at their current rates.
  final double weeklyInterest;

  /// Estimated total of the payments that were missed.
  final double amountBehind;

  const ColonyDebtSummary._({
    required this.principal,
    required this.loanCount,
    required this.weeklyInterest,
    required this.amountBehind,
  });

  factory ColonyDebtSummary.fromLoans(Iterable<Loan> loans) {
    var principal = 0.0;
    var loanCount = 0;
    var weeklyInterest = 0.0;
    var amountBehind = 0.0;
    for (final loan in loans) {
      if (loan.isPaidOff) continue;
      principal += loan.currentPrincipal;
      loanCount++;
      weeklyInterest += loan.currentPrincipal * loan.currentInterestRate;
      amountBehind += loan.estimatedMissedAmount;
    }
    return ColonyDebtSummary._(
      principal: principal,
      loanCount: loanCount,
      weeklyInterest: weeklyInterest,
      amountBehind: amountBehind,
    );
  }

  /// How many weeks of [weeklyGdp] the debt equals, or null without any GDP.
  double? weeksOfGdp(double weeklyGdp) {
    return weeklyGdp <= 0 ? null : principal / weeklyGdp;
  }
}
