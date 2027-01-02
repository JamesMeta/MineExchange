import 'package:economycraft/classes/loan_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('weekly payment clears the loan with weekly interest', () {
    final payment = LoanCalculator.weeklyPayment(
      principal: 1000,
      weeklyRate: 0.05,
      weeks: 12,
    );
    expect(payment, 112.83);

    var remaining = 1000.0;
    for (var week = 0; week < 12; week++) {
      remaining = remaining * 1.05 - payment;
    }
    expect(remaining, closeTo(0, 0.2));
  });

  test('handles no interest, no weeks left and paid off loans', () {
    double pay(double principal, double rate, int weeks) =>
        LoanCalculator.weeklyPayment(
          principal: principal,
          weeklyRate: rate,
          weeks: weeks,
        );
    expect(pay(1200, 0, 12), 100);
    expect(pay(500, 0.05, 0), 500);
    expect(pay(0, 0.05, 12), 0);
  });

  test('the largest loan is affordable, within a cent', () {
    for (final rate in [0.0, 0.03, 0.07]) {
      for (var weeks = 1; weeks <= 12; weeks++) {
        final principal = LoanCalculator.maxPrincipal(
          payment: 250,
          weeklyRate: rate,
          weeks: weeks,
        );
        expect(
          LoanCalculator.weeklyPayment(
            principal: principal,
            weeklyRate: rate,
            weeks: weeks,
          ),
          closeTo(250, 0.011),
        );
      }
    }
  });

  test('rounds down to a tidy amount', () {
    for (final (amount, rounded) in [
      (3172.30, 3100.0),
      (634.9, 630.0),
      (100.0, 100.0),
      (57.8, 57.0),
      (0.4, 0.0),
    ]) {
      expect(LoanCalculator.roundAmountBelow(amount), rounded);
    }
  });

  test('remaining principals run from the full amount to 0', () {
    final remaining = LoanCalculator.remainingPrincipals(
      principal: 1000,
      weeklyRate: 0.05,
      weeks: 6,
    );
    expect(remaining.length, 7);
    expect(remaining.first, 1000);
    expect(remaining.last, 0);
  });
}
