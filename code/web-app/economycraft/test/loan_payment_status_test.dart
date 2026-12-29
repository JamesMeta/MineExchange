import 'package:economycraft/classes/loan_payment_status.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  LoanPaymentState stateOn(DateTime now, {bool autoPay = false}) {
    final loan = Loan.fromMap({
      'principal': 1000,
      'current_interest_rate': 0.05,
      'remaining_installments': 12,
      'next_payment_due': '2026-12-29',
      'auto_pay': autoPay,
    });
    return LoanPaymentStatus.fromLoan(loan, now: now).state;
  }

  test('a loan is overdue only after its due day', () {
    expect(stateOn(DateTime(2026, 12, 29, 23)), LoanPaymentState.notSet);
    expect(stateOn(DateTime(2026, 12, 30)), LoanPaymentState.overdue);
  });

  test('auto-pay covers the installment without a pledge', () {
    expect(
      stateOn(DateTime(2026, 12, 29), autoPay: true),
      LoanPaymentState.autoPay,
    );
  });
}
