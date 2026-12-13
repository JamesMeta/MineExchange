import 'package:economycraft/classes/loan_payment_status.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One row in the loans block: amount due, due date and whether the next
/// installment is already covered (set payment or auto-pay).
class LoanStatusTile extends StatelessWidget {
  final LoanPaymentStatus status;
  final VoidCallback onTap;

  const LoanStatusTile({super.key, required this.status, required this.onTap});

  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat('MMM d');

  @override
  Widget build(BuildContext context) {
    final theme = _colorThemeFor(status.state);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.light,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border(left: BorderSide(color: theme.primary, width: 4)),
            ),
            child: Row(
              children: [
                Expanded(child: _buildDetails()),
                const SizedBox(width: 8),
                _buildStatusBadge(theme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetails() {
    final loan = status.loan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_currencyFormat.format(status.amountDue)} due ${_dueLabel()}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Loan #${loan.id} · ${_currencyFormat.format(loan.currentPrincipal)} left'
          ' · ${loan.remainingInstallments} installments',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        if (status.state == LoanPaymentState.partiallySet)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${_currencyFormat.format(loan.currentPaymentAmount)} of '
              '${_currencyFormat.format(status.amountDue)} set aside',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.warningAmberDark,
              ),
            ),
          ),
        if (loan.missedPayments > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${loan.missedPayments} missed payment'
              '${loan.missedPayments == 1 ? '' : 's'}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.errorRedDark,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatusBadge(AppColorTheme theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.primary),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_iconFor(status.state), size: 14, color: theme.dark),
          const SizedBox(width: 4),
          Text(
            _labelFor(status.state),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.dark,
            ),
          ),
        ],
      ),
    );
  }

  String _dueLabel() {
    final dueDate = status.dueDate;
    if (dueDate == null) return '(date unknown)';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final daysUntilDue = dueDay.difference(today).inDays;

    if (daysUntilDue < 0) return '${_dateFormat.format(dueDate)} (past due)';
    if (daysUntilDue == 0) return 'today';
    if (daysUntilDue == 1) return 'tomorrow';
    return 'in $daysUntilDue days (${_dateFormat.format(dueDate)})';
  }

  AppColorTheme _colorThemeFor(LoanPaymentState state) {
    return switch (state) {
      LoanPaymentState.autoPay => AppColorThemes.diamond,
      LoanPaymentState.paymentSet => AppColorThemes.emerald,
      LoanPaymentState.partiallySet => AppColorThemes.warning,
      LoanPaymentState.notSet => AppColorThemes.warning,
      LoanPaymentState.overdue => AppColorThemes.error,
    };
  }

  IconData _iconFor(LoanPaymentState state) {
    return switch (state) {
      LoanPaymentState.autoPay => Icons.autorenew,
      LoanPaymentState.paymentSet => Icons.check_circle,
      LoanPaymentState.partiallySet => Icons.timelapse,
      LoanPaymentState.notSet => Icons.schedule,
      LoanPaymentState.overdue => Icons.warning_amber_rounded,
    };
  }

  String _labelFor(LoanPaymentState state) {
    return switch (state) {
      LoanPaymentState.autoPay => 'Auto-pay',
      LoanPaymentState.paymentSet => 'Payment set',
      LoanPaymentState.partiallySet => 'Partial',
      LoanPaymentState.notSet => 'Not set',
      LoanPaymentState.overdue => 'Overdue',
    };
  }
}
