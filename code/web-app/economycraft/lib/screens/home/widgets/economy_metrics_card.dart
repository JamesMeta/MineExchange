import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Compact block with the central bank's current inflation and interest rate.
class EconomyMetricsCard extends StatelessWidget {
  final Future<
    ({double interestRate, double inflation, double costMultiplier})?
  >
  metricsFuture;

  const EconomyMetricsCard({super.key, required this.metricsFuture});

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Central Bank',
      icon: Icons.account_balance,
      colorTheme: AppColorThemes.lapis,
      child: FutureBuilder<
        ({double interestRate, double inflation, double costMultiplier})?
      >(
        future: metricsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const DashboardLoadingPlaceholder(height: 72);
          }
          final metrics = snapshot.data;
          if (snapshot.hasError || metrics == null) {
            return const DashboardEmptyState.error(
              message: 'Economy metrics unavailable.',
            );
          }
          return Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Inflation',
                  value: metrics.inflation,
                  icon: Icons.trending_up,
                  colorTheme: AppColorThemes.warning,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  label: 'Weekly Interest Rate',
                  value: metrics.interestRate,
                  icon: Icons.percent,
                  colorTheme: AppColorThemes.diamond,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final AppColorTheme colorTheme;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.colorTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorTheme.light,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: colorTheme.dark),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 12, color: colorTheme.dark),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Rates are stored as fractions (0.05 == 5%).
          Text(
            '${(value * 100).toStringAsFixed(2)}%',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
