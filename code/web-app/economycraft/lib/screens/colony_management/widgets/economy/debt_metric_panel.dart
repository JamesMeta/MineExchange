import 'package:economycraft/classes/colony_debt_summary.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One side of the debt card: whose debt it is, how much, and what it costs.
class DebtMetricPanel extends StatelessWidget {
  final String title;
  final String description;
  final Color color;
  final ColonyDebtSummary debt;
  final double weeklyGdp;

  /// Figures only this panel has, as label and value.
  final List<(String, String)> extraDetails;

  const DebtMetricPanel({
    super.key,
    required this.title,
    required this.description,
    required this.color,
    required this.debt,
    required this.weeklyGdp,
    this.extraDetails = const [],
  });

  @override
  Widget build(BuildContext context) {
    final isBehind = debt.amountBehind > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            formatWholeCurrency(debt.principal),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            _gdpComparison,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          _buildDetail('Loans', debt.loanCount.toString()),
          _buildDetail(
            'Interest per week',
            formatWholeCurrency(debt.weeklyInterest),
          ),
          _buildDetail(
            'Behind on payments (est.)',
            formatWholeCurrency(debt.amountBehind),
            valueColor: isBehind ? AppColors.errorRedDark : null,
          ),
          for (final (label, value) in extraDetails) _buildDetail(label, value),
        ],
      ),
    );
  }

  String get _gdpComparison {
    if (debt.principal <= 0) return 'No outstanding loans';
    final weeks = debt.weeksOfGdp(weeklyGdp);
    if (weeks == null) return 'No GDP to compare with yet';
    return 'Equal to ${weeks.toStringAsFixed(1)} weeks of GDP';
  }

  Widget _buildDetail(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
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
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
