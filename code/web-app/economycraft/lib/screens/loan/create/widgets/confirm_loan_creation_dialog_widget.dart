import 'dart:math';

import 'package:economycraft/classes/interest_rate_format.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shows what the new loan will cost. Closes with true if the player accepts.
class ConfirmLoanCreationDialogWidget extends StatelessWidget {
  final bool fixedRate;
  final bool autoPay;
  final double loanAmount;
  final int loanWeekDuration;

  /// The loan's own rate, including the extra for a fixed rate.
  final double weeklyRate;
  final double weeklyPayment;
  final String Function(double) formatCurrency;

  const ConfirmLoanCreationDialogWidget({
    super.key,
    required this.fixedRate,
    required this.autoPay,
    required this.loanAmount,
    required this.loanWeekDuration,
    required this.weeklyRate,
    required this.weeklyPayment,
    required this.formatCurrency,
  });

  static const double _width = 420;

  @override
  Widget build(BuildContext context) {
    final totalRepayment = weeklyPayment * loanWeekDuration;
    final totalInterest = max(0.0, totalRepayment - loanAmount);
    // A variable rate can change, and the amounts with it
    final estimate = fixedRate ? '' : ' (estimate)';

    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warningAmber,
            size: 28,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Confirm Loan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: _width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Please review your loan details carefully:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            _buildConfirmationRow('Principal', formatCurrency(loanAmount)),
            _buildConfirmationRow(
              'Duration',
              '$loanWeekDuration week${loanWeekDuration != 1 ? 's' : ''}',
            ),
            _buildConfirmationRow(
              'Interest Rate',
              '${InterestRateFormat.weekly(weeklyRate)}, '
                  '${fixedRate ? 'fixed' : 'variable'}',
            ),
            _buildConfirmationRow('Auto-Pay', autoPay ? 'Enabled' : 'Disabled'),
            const Divider(height: 20),
            _buildConfirmationRow(
              'Weekly Payment$estimate',
              formatCurrency(weeklyPayment),
            ),
            _buildConfirmationRow(
              'Total Interest$estimate',
              formatCurrency(totalInterest),
            ),
            _buildConfirmationRow(
              'Total to Repay$estimate',
              formatCurrency(totalRepayment),
            ),
            const SizedBox(height: 20),
            _buildWarning(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(false),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: () => context.pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.emeraldGreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            elevation: 0,
          ),
          child: const Text('Confirm & Create Loan'),
        ),
      ],
    );
  }

  Widget _buildWarning() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningAmberLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.warningAmber.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            color: AppColors.warningAmber,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'By taking this loan you agree to make timely weekly '
              'payments. Failure to meet payment obligations will '
              'result in missed payment penalties, increased interest '
              'rates, and potential retaliation by Illager Bank.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[800],
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
