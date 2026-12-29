import 'package:economycraft/classes/colony_debt_summary.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/chart_skeleton.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/debt_history_chart.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/debt_metric_panel.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/debt_panel_skeleton.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Colony debt (the owner's own loans) next to the combined debt of every
/// other citizen, with how both have changed and who owes the most.
class ColonyDebtCard extends StatelessWidget {
  static const double _wideLayoutBreakpoint = 700;
  static const int _topDebtorCount = 5;
  static const Color _ownerColor = AppColors.lapisBlue;
  static const Color _citizenColor = AppColors.warningAmberDark;

  final Company colony;
  final Future<List<Loan>?> ownerLoansFuture;
  final Future<List<ColonyCitizen>?> citizensFuture;
  final Future<List<ColonyHistoryEntry>?> historyFuture;
  final VoidCallback onViewCitizens;

  const ColonyDebtCard({
    super.key,
    required this.colony,
    required this.ownerLoansFuture,
    required this.citizensFuture,
    required this.historyFuture,
    required this.onViewCitizens,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Debt',
      icon: Icons.request_quote_outlined,
      colorTheme: AppColorThemes.warning,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPair(isWide, _buildOwnerPanel(), _buildCitizenPanel()),
              const SizedBox(height: 20),
              _buildPair(isWide, _buildHistory(), _buildTopDebtors()),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPair(bool isWide, Widget first, Widget second) {
    if (!isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const SizedBox(height: 20), second],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 20),
        Expanded(child: second),
      ],
    );
  }

  // ── Panels ─────────────────────────────────────────────────────────────────

  Widget _buildOwnerPanel() {
    return EconomyCardBody<List<Loan>>(
      future: ownerLoansFuture,
      skeleton: const DebtPanelSkeleton(detailCount: 3),
      builder:
          (context, loans) => DebtMetricPanel(
            title: 'Colony debt',
            description: 'Your own loans as the colony\'s owner',
            color: _ownerColor,
            debt: ColonyDebtSummary.fromLoans(loans),
            weeklyGdp: colony.evaluation,
          ),
    );
  }

  Widget _buildCitizenPanel() {
    return EconomyCardBody<List<ColonyCitizen>>(
      future: citizensFuture,
      skeleton: const DebtPanelSkeleton(detailCount: 5),
      builder: (context, allCitizens) {
        final citizens = _withoutOwner(allCitizens);
        final inDebt = citizens.where((c) => c.activeLoans.isNotEmpty).length;
        final behind = citizens.where((c) => c.isBehindOnPayments).length;

        return DebtMetricPanel(
          title: 'Citizen debt',
          description: 'Loans of every other citizen combined',
          color: _citizenColor,
          debt: ColonyDebtSummary.fromLoans(citizens.expand((c) => c.loans)),
          weeklyGdp: colony.evaluation,
          extraDetails: [
            ('Citizens in debt', '$inDebt of ${citizens.length}'),
            ('Citizens behind on payments', behind.toString()),
          ],
        );
      },
    );
  }

  // ── History and biggest debts ──────────────────────────────────────────────

  Widget _buildHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeading('Debt over time'),
        const SizedBox(height: 10),
        EconomyCardBody<List<ColonyHistoryEntry>>(
          future: historyFuture,
          skeleton: const SkeletonShimmer(
            child: ChartSkeleton(chartHeight: 200),
          ),
          builder:
              (context, history) => DebtHistoryChart(
                history: history,
                ownerColor: _ownerColor,
                citizenColor: _citizenColor,
              ),
        ),
      ],
    );
  }

  Widget _buildTopDebtors() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _buildHeading('Biggest citizen debts')),
            TextButton(
              onPressed: onViewCitizens,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.diamondBlueDark,
              ),
              child: const Text('View in Citizens'),
            ),
          ],
        ),
        EconomyCardBody<List<ColonyCitizen>>(
          future: citizensFuture,
          skeleton: const SkeletonShimmer(
            child: ListSkeleton(rowCount: _topDebtorCount, rowHeight: 32),
          ),
          builder: (context, allCitizens) {
            final debtors =
                _withoutOwner(
                    allCitizens,
                  ).where((citizen) => citizen.totalDebt > 0).toList()
                  ..sort((a, b) => b.totalDebt.compareTo(a.totalDebt));
            if (debtors.isEmpty) {
              return const Text(
                'No citizen has an outstanding loan.',
                style: TextStyle(color: AppColors.textMuted),
              );
            }
            return Column(
              children: [
                for (final citizen in debtors.take(_topDebtorCount))
                  _buildDebtor(citizen),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildHeading(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildDebtor(ColonyCitizen citizen) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(citizen.player.name, overflow: TextOverflow.ellipsis),
          ),
          if (citizen.isBehindOnPayments) ...[
            const SizedBox(width: 8),
            Tooltip(
              message: '${citizen.missedPayments} missed payments',
              child: const Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: AppColors.errorRedDark,
              ),
            ),
          ],
          const SizedBox(width: 8),
          Text(
            formatWholeCurrency(citizen.totalDebt),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  /// The owner's loans are colony debt, so they aren't counted twice.
  List<ColonyCitizen> _withoutOwner(List<ColonyCitizen> citizens) {
    return [
      for (final citizen in citizens)
        if (citizen.player.id != colony.userId) citizen,
    ];
  }
}
