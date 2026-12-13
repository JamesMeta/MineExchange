import 'package:economycraft/classes/loan_payment_status.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/screens/home/widgets/dashboard_card.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:economycraft/screens/home/widgets/loan_status_tile.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Block listing the player's active loans, soonest due first, and how many
/// are already covered for their next installment.
class LoansSummaryCard extends StatelessWidget {
  final Future<List<Loan>?> loansFuture;
  final VoidCallback onViewAllLoans;
  final VoidCallback onCreateLoan;
  final ValueChanged<Loan> onViewLoan;

  const LoansSummaryCard({
    super.key,
    required this.loansFuture,
    required this.onViewAllLoans,
    required this.onCreateLoan,
    required this.onViewLoan,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Illager Loans',
      icon: Icons.local_atm_rounded,
      colorTheme: AppColorThemes.error,
      actionLabel: 'All loans',
      onActionPressed: onViewAllLoans,
      child: FutureBuilder<List<Loan>?>(
        future: loansFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const DashboardLoadingPlaceholder(height: 160);
          }
          final loans = snapshot.data;
          if (snapshot.hasError || loans == null) {
            return const DashboardEmptyState.error(
              message: 'Could not load your loans.',
            );
          }
          return _buildContent(_toSortedStatuses(loans));
        },
      ),
    );
  }

  Widget _buildContent(List<LoanPaymentStatus> statuses) {
    if (statuses.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DashboardEmptyState(
            icon: Icons.handshake_outlined,
            message: 'You have no active loans.',
          ),
          _buildCreateLoanButton(),
        ],
      );
    }

    final readyCount = statuses.where((status) => status.isReady).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$readyCount of ${statuses.length} ready for their next due date',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        ...statuses.map(
          (status) => LoanStatusTile(
            status: status,
            onTap: () => onViewLoan(status.loan),
          ),
        ),
      ],
    );
  }

  Widget _buildCreateLoanButton() {
    return OutlinedButton.icon(
      onPressed: onCreateLoan,
      icon: const Icon(Icons.add, size: 18),
      label: const Text('Take out a loan'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.errorRedDark,
        side: const BorderSide(color: AppColors.errorRedSoft),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// Active loans only, ordered so the next due installment is first.
  List<LoanPaymentStatus> _toSortedStatuses(List<Loan> loans) {
    final statuses =
        loans
            .where((loan) => loan.remainingInstallments > 0)
            .map(LoanPaymentStatus.fromLoan)
            .toList();

    statuses.sort((a, b) {
      final aDue = a.dueDate;
      final bDue = b.dueDate;
      if (aDue == null && bDue == null) return 0;
      if (aDue == null) return 1;
      if (bDue == null) return -1;
      return aDue.compareTo(bDue);
    });
    return statuses;
  }
}
