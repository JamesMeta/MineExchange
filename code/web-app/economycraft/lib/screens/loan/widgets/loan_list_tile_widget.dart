import 'package:economycraft/classes/interest_rate_format.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Where a loan stands, from the borrower's point of view. Listed in order
/// of priority: a loan shows the first status that applies.
enum _LoanStatus {
  paidOff('Paid off', Icons.check_circle_outline),
  behind('Behind on payments', Icons.error_outline),
  noPledge('No payment pledged', Icons.money_off_outlined),
  underPledged('Pledge too low', Icons.trending_down),
  onTrack('On track', Icons.verified_outlined);

  final String label;
  final IconData icon;

  const _LoanStatus(this.label, this.icon);

  static _LoanStatus of(Loan loan) {
    if (loan.isPaidOff) return paidOff;
    if (loan.missedPayments > 0) return behind;
    if (loan.autoPay) return onTrack;
    if (loan.currentPaymentAmount <= 0) return noPledge;
    if (loan.pledgeShortfall > _shortfallTolerance) return underPledged;
    return onTrack;
  }

  /// Ignore shortfalls under a cent, from rounding.
  static const double _shortfallTolerance = 0.005;

  AppColorTheme get colorTheme {
    return switch (this) {
      paidOff => AppColorThemes.emerald,
      behind => AppColorThemes.error,
      noPledge || underPledged => AppColorThemes.warning,
      onTrack => AppColorThemes.diamond,
    };
  }
}

/// One loan in the loans list: its status, how much is left, this week's
/// installment against the borrower's pledge, and the loan's terms.
class LoanListTileWidget extends StatelessWidget {
  final Loan loan;
  final VoidCallback onTap;

  const LoanListTileWidget({
    super.key,
    required this.loan,
    required this.onTap,
  });

  static const double _cornerRadius = 14;
  static const double _statusStripWidth = 5;
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat('MMM d');

  @override
  Widget build(BuildContext context) {
    final status = _LoanStatus.of(loan);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surfaceWhite,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cornerRadius),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          // The status strip is drawn separately: a border with a different
          // coloured side can't have rounded corners.
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  16 + _statusStripWidth,
                  16,
                  16,
                  16,
                ),
                child: _buildContent(status),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: _statusStripWidth,
                child: ColoredBox(color: status.colorTheme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(_LoanStatus status) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(status),
        const SizedBox(height: 12),
        _buildRepaymentProgress(status),
        if (!loan.isPaidOff) ...[
          const SizedBox(height: 14),
          _buildDetailCells(),
        ],
        if (status == _LoanStatus.behind) ...[
          const SizedBox(height: 12),
          _buildBehindBanner(),
        ] else if (status == _LoanStatus.noPledge ||
            status == _LoanStatus.underPledged) ...[
          const SizedBox(height: 12),
          _buildPledgeBanner(status),
        ],
      ],
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  /// Loan number and status on the left, amount still owed on the right.
  Widget _buildHeader(_LoanStatus status) {
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Loan #${loan.id}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              _buildChip(status.label, status.icon, status.colorTheme),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _currencyFormat.format(loan.amountOwed),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const Text(
              'still owed',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(width: 4),
        const Icon(Icons.chevron_right, color: AppColors.textMuted),
      ],
    );
  }

  // ── Progress ───────────────────────────────────────────────────────────────

  Widget _buildRepaymentProgress(_LoanStatus status) {
    final repaidPrincipal = loan.startingPrincipal - loan.currentPrincipal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: loan.repaidFraction,
            minHeight: 8,
            backgroundColor: AppColors.surfaceMuted,
            color: status.colorTheme.dark,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                '${_currencyFormat.format(repaidPrincipal.clamp(0, double.infinity))} '
                'of ${_currencyFormat.format(loan.startingPrincipal)} repaid',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Text(
              NumberFormat.percentPattern().format(loan.repaidFraction),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Details ────────────────────────────────────────────────────────────────

  /// Next payment, this week's installment vs pledge, and the loan's terms.
  Widget _buildDetailCells() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _buildCell(
          icon: Icons.event_outlined,
          label: 'Next payment',
          value: _formatDueDate(),
          valueColor: _isOverdue() ? AppColors.errorRedDark : null,
        ),
        _buildCell(
          icon: Icons.receipt_long_outlined,
          label: 'Due this week',
          value: _currencyFormat.format(loan.nextInstallmentDue),
        ),
        _buildCell(
          icon: Icons.savings_outlined,
          label: 'You pledged',
          value: _currencyFormat.format(loan.currentPaymentAmount),
          valueColor:
              loan.pledgeShortfall > 0
                  ? AppColors.warningAmberDark
                  : AppColors.emeraldGreenDark,
        ),
        _buildCell(
          icon: Icons.hourglass_bottom,
          label: 'Weeks left',
          value: loan.remainingInstallments.toString(),
        ),
        _buildCell(
          icon: Icons.percent,
          label: loan.fixedRate ? 'Fixed rate' : 'Variable rate',
          value: InterestRateFormat.weekly(loan.currentInterestRate),
        ),
        _buildCell(
          icon: loan.autoPay ? Icons.autorenew : Icons.sync_disabled,
          label: 'Auto-pay',
          value: loan.autoPay ? 'On' : 'Off',
          colorTheme:
              loan.autoPay ? AppColorThemes.emerald : AppColorThemes.warning,
        ),
      ],
    );
  }

  /// A labelled value. [colorTheme] tints the whole cell so it stands out.
  Widget _buildCell({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    AppColorTheme? colorTheme,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 130),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorTheme?.light ?? AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colorTheme?.primary ?? AppColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: colorTheme?.dark ?? AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: valueColor ?? colorTheme?.dark ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ── Banners ────────────────────────────────────────────────────────────────

  Widget _buildBehindBanner() {
    final missed = loan.missedPayments;

    return _buildBanner(
      colorTheme: AppColorThemes.error,
      icon: Icons.error_outline,
      text:
          '$missed missed payment${missed == 1 ? '' : 's'}, about '
          '${_currencyFormat.format(loan.estimatedMissedAmount)} behind. '
          'Missed payments hurt your colony\'s reputation. Open the loan to '
          'check your weekly pledge.',
    );
  }

  Widget _buildPledgeBanner(_LoanStatus status) {
    final text =
        status == _LoanStatus.noPledge
            ? 'Nothing will be withdrawn at the next payment, so it will be '
                'missed. Open the loan to pledge a payment.'
            : 'Your pledge is about '
                '${_currencyFormat.format(loan.pledgeShortfall)} short of '
                'this week\'s installment. Raise it to avoid a missed payment.';

    return _buildBanner(
      colorTheme: AppColorThemes.warning,
      icon: status.icon,
      text: text,
    );
  }

  Widget _buildBanner({
    required AppColorTheme colorTheme,
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorTheme.light,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colorTheme.dark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, IconData icon, AppColorTheme colorTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colorTheme.light,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colorTheme.dark),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorTheme.dark,
            ),
          ),
        ],
      ),
    );
  }

  // ── Dates ──────────────────────────────────────────────────────────────────

  DateTime? get _dueDate => DateTime.tryParse(loan.nextPaymentDue);

  /// Whole days from today until the due date; negative once overdue.
  int? get _daysUntilDue {
    final dueDate = _dueDate;
    if (dueDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return dueDay.difference(today).inDays;
  }

  bool _isOverdue() => (_daysUntilDue ?? 0) < 0;

  String _formatDueDate() {
    final dueDate = _dueDate;
    final days = _daysUntilDue;
    if (dueDate == null || days == null) return '—';

    final date = _dateFormat.format(dueDate);
    if (days < 0) return '$date · overdue';
    if (days == 0) return '$date · today';
    if (days == 1) return '$date · tomorrow';
    return '$date · in $days days';
  }
}
