import 'dart:math';

import 'package:economycraft/classes/loan_calculator.dart';

class Loan {
  final int id;
  final String createdAt;
  final String userId;
  final double currentPrincipal;
  final double startingPrincipal;
  final double currentInterestRate;

  /// What the borrower has pledged to have withdrawn automatically at each
  /// weekly payment. Not the amount currently due.
  final double currentPaymentAmount;
  final double totalPaid;
  final String nextPaymentDue;
  final int missedPayments;

  /// Installments left; only decreases on a successful full payment.
  final int remainingInstallments;
  final bool fixedRate;
  final bool autoPay;

  const Loan({
    required this.id,
    required this.createdAt,
    required this.userId,
    required this.currentPrincipal,
    required this.startingPrincipal,
    required this.currentInterestRate,
    required this.currentPaymentAmount,
    required this.totalPaid,
    required this.nextPaymentDue,
    required this.missedPayments,
    required this.remainingInstallments,
    required this.fixedRate,
    required this.autoPay,
  });

  /// Estimated size of one installment: the remaining principal spread over
  /// the remaining installments. All of it if no installments are left.
  double get estimatedInstallment {
    if (remainingInstallments <= 0) return currentPrincipal;
    return currentPrincipal / remainingInstallments;
  }

  /// Estimated amount needed to cover the missed payments, capped at the
  /// remaining principal.
  ///
  /// Slightly high: the remaining principal includes interest added since
  /// the payments were missed. Close enough for the simulation.
  double get estimatedMissedAmount {
    final estimate = estimatedInstallment * missedPayments;
    return estimate > currentPrincipal ? currentPrincipal : estimate;
  }

  bool get isPaidOff => currentPrincipal <= 0;

  /// What is left to pay. The stored principal can end up slightly below 0.
  double get amountOwed => max(0, currentPrincipal);

  /// All the interest added to the loan so far, whether or not it has been
  /// paid yet.
  double get interestCharged =>
      max(0, totalPaid + currentPrincipal - startingPrincipal);

  /// The amount due at the next weekly installment.
  double get nextInstallmentDue => LoanCalculator.weeklyPayment(
    principal: currentPrincipal,
    weeklyRate: currentInterestRate,
    weeks: remainingInstallments,
  );

  /// How far the pledged payment falls short of [nextInstallmentDue], or 0 if
  /// the pledge covers it. Always 0 with auto-pay, which ignores the pledge and
  /// takes the full installment.
  double get pledgeShortfall {
    if (autoPay) return 0;
    final shortfall = nextInstallmentDue - currentPaymentAmount;
    return shortfall > 0 ? shortfall : 0;
  }

  /// Fraction of the starting principal repaid so far, from 0 to 1.
  double get repaidFraction {
    if (startingPrincipal <= 0) return 0;
    return ((startingPrincipal - currentPrincipal) / startingPrincipal).clamp(
      0.0,
      1.0,
    );
  }

  factory Loan.fromMap(Map<String, dynamic> map) {
    return Loan(
      id:
          map['id'] is int
              ? map['id'] as int
              : int.tryParse(map['id'].toString()) ?? 0,
      createdAt:
          map['created_at']?.toString() ?? map['createdAt']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? map['userId']?.toString() ?? '',
      currentPrincipal:
          map['principal'] is num
              ? (map['principal'] as num).toDouble()
              : double.tryParse(map['principal'].toString()) ?? 0.0,
      startingPrincipal:
          map['starting_principal'] is num
              ? (map['starting_principal'] as num).toDouble()
              : double.tryParse(map['starting_principal'].toString()) ?? 0.0,
      currentInterestRate:
          map['current_interest_rate'] is num
              ? (map['current_interest_rate'] as num).toDouble()
              : double.tryParse(map['current_interest_rate'].toString()) ?? 0.0,
      currentPaymentAmount:
          map['current_payment_amount'] is num
              ? (map['current_payment_amount'] as num).toDouble()
              : double.tryParse(map['current_payment_amount'].toString()) ??
                  0.0,
      totalPaid:
          map['total_paid'] is num
              ? (map['total_paid'] as num).toDouble()
              : double.tryParse(map['total_paid'].toString()) ?? 0.0,
      nextPaymentDue:
          map['next_payment_due']?.toString() ??
          map['nextPaymentDue']?.toString() ??
          '',
      missedPayments:
          map['missed_payments'] is int
              ? map['missed_payments'] as int
              : int.tryParse(map['missed_payments'].toString()) ?? 0,
      remainingInstallments:
          map['remaining_installments'] is int
              ? map['remaining_installments'] as int
              : int.tryParse(map['remaining_installments'].toString()) ?? 0,
      fixedRate:
          map['fixed_rate'] is bool
              ? map['fixed_rate'] as bool
              : (map['fixed_rate']?.toString().toLowerCase() == 'true'),
      autoPay:
          map['auto_pay'] is bool
              ? map['auto_pay'] as bool
              : (map['auto_pay']?.toString().toLowerCase() == 'true'),
    );
  }
}
