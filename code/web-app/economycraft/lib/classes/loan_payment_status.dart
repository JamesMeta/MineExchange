import 'package:economycraft/classes/modals/loan.dart';

/// Readiness of a loan for its next installment, derived from a [Loan] row.
enum LoanPaymentState {
  /// Auto-pay is on, so the installment will be taken automatically.
  autoPay,

  /// The player has already set aside enough for the next installment.
  paymentSet,

  /// The player has set aside some, but not all, of the next installment.
  partiallySet,

  /// Nothing has been set aside for the next installment yet.
  notSet,

  /// The due date has passed without the installment being covered.
  overdue,
}

/// View model describing a loan's upcoming installment for the dashboard.
class LoanPaymentStatus {
  final Loan loan;
  final double amountDue;
  final DateTime? dueDate;
  final LoanPaymentState state;

  const LoanPaymentStatus({
    required this.loan,
    required this.amountDue,
    required this.dueDate,
    required this.state,
  });

  /// Whether the next installment is already taken care of.
  bool get isReady =>
      state == LoanPaymentState.autoPay || state == LoanPaymentState.paymentSet;

  factory LoanPaymentStatus.fromLoan(Loan loan, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final dueDate = DateTime.tryParse(loan.nextPaymentDue)?.toLocal();
    final amountDue =
        loan.remainingInstallments > 0
            ? loan.currentPrincipal / loan.remainingInstallments
            : loan.currentPrincipal;

    return LoanPaymentStatus(
      loan: loan,
      amountDue: amountDue,
      dueDate: dueDate,
      state: _resolveState(loan, amountDue, dueDate, currentTime),
    );
  }

  static LoanPaymentState _resolveState(
    Loan loan,
    double amountDue,
    DateTime? dueDate,
    DateTime now,
  ) {
    if (loan.autoPay) return LoanPaymentState.autoPay;
    if (loan.currentPaymentAmount >= amountDue) {
      return LoanPaymentState.paymentSet;
    }
    if (dueDate != null && dueDate.isBefore(now)) {
      return LoanPaymentState.overdue;
    }
    if (loan.currentPaymentAmount > 0) return LoanPaymentState.partiallySet;
    return LoanPaymentState.notSet;
  }
}
