import 'dart:math' as math;

import 'package:economycraft/classes/colony_revenue_summary.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/tax_rate_step.dart';
import 'package:economycraft/common_widgets/chart_legend_item.dart';
import 'package:economycraft/common_widgets/chart_tooltip_card.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/revenue_chart_skeleton.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// What the revenue chart draws. [policyEvents] is null when it could not be
/// loaded; the tax rate is then left out.
typedef RevenueChartData =
    ({ColonyRevenueSummary revenue, List<ColonyPolicyEvent>? policyEvents});

/// Sales tax and tariffs collected over time, above a strip showing the tax
/// rate on the same dates.
class RevenueChartCard extends StatelessWidget {
  static const Color _salesTaxColor = AppColors.emeraldGreenDark;
  static const Color _tariffColor = AppColors.lapisBlue;
  static const Color _taxRateColor = AppColors.textPrimary;

  final Future<RevenueChartData?> dataFuture;
  final double currentTaxRate;

  const RevenueChartCard({
    super.key,
    required this.dataFuture,
    required this.currentTaxRate,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Government revenue',
      icon: Icons.account_balance_outlined,
      child: EconomyCardBody<RevenueChartData>(
        future: dataFuture,
        skeleton: const RevenueChartSkeleton(),
        builder: (context, data) {
          final revenue = data.revenue;
          final policyEvents = data.policyEvents;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildLegend(revenue),
              const SizedBox(height: 12),
              if (revenue.total == 0)
                const DashboardEmptyState(
                  icon: Icons.account_balance_outlined,
                  message:
                      'No tax or tariffs collected in this range. Today\'s '
                      'revenue appears once the day is over.',
                )
              else
                _buildRevenueChart(revenue),
              const SizedBox(height: 16),
              const Text(
                'Tax rate',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              if (policyEvents == null)
                const DashboardEmptyState.error(
                  message: 'Could not load the tax rate history.',
                )
              else
                _buildTaxRateChart(revenue, policyEvents),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLegend(ColonyRevenueSummary revenue) {
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        ChartLegendItem(
          color: _salesTaxColor,
          label: 'Sales tax',
          value: formatWholeCurrency(revenue.totalSalesTax),
        ),
        ChartLegendItem(
          color: _tariffColor,
          label: 'Tariffs',
          value: formatWholeCurrency(revenue.totalTariffs),
        ),
        Text(
          revenue.buckets.isWeekly ? 'Weekly totals' : 'Daily totals',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildRevenueChart(ColonyRevenueSummary revenue) {
    final buckets = revenue.buckets;
    final indices = List.generate(buckets.length, (index) => index);

    return TimeSeriesChart(
      height: 220,
      formatValue: formatCompactCurrency,
      start: buckets.axisStart,
      end: buckets.axisEnd,
      minValue: 0,
      tooltipFor:
          (index) => ChartTooltipContent(
            title: buckets.labelOf(index),
            lines: [
              ChartLegendItem(
                color: _salesTaxColor,
                label: 'Sales tax',
                value: formatWholeCurrency(revenue.salesTax[index]),
              ),
              ChartLegendItem(
                color: _tariffColor,
                label: 'Tariffs',
                value: formatWholeCurrency(revenue.tariffs[index]),
              ),
            ],
          ),
      series: [
        _buildColumns(revenue, indices, revenue.salesTax, _salesTaxColor),
        _buildColumns(revenue, indices, revenue.tariffs, _tariffColor),
      ],
    );
  }

  StackedColumnSeries<int, DateTime> _buildColumns(
    ColonyRevenueSummary revenue,
    List<int> indices,
    List<double> amounts,
    Color color,
  ) {
    return StackedColumnSeries<int, DateTime>(
      dataSource: indices,
      xValueMapper: (index, _) => revenue.buckets.endOf(index),
      yValueMapper: (index, _) => amounts[index],
      animationDuration: 0,
      color: color,
      width: 0.7,
      borderColor: AppColors.surfaceWhite,
      borderWidth: 1,
    );
  }

  /// The rate has its own chart rather than a second axis, which would make
  /// it look comparable with the dollar amounts.
  Widget _buildTaxRateChart(
    ColonyRevenueSummary revenue,
    List<ColonyPolicyEvent> policyEvents,
  ) {
    final buckets = revenue.buckets;
    final steps = TaxRateStep.fromEvents(
      policyEvents,
      currentRate: currentTaxRate,
      start: buckets.axisStart,
      end: buckets.axisEnd,
    );
    final highestRate = steps.map((step) => step.rate).reduce(math.max);

    return TimeSeriesChart(
      height: 100,
      formatValue: formatRatePercent,
      start: buckets.axisStart,
      end: buckets.axisEnd,
      minValue: 0,
      maxValue: highestRate == 0 ? 0.1 : highestRate * 1.25,
      tooltipFor:
          (index) => ChartTooltipContent(
            title: formatShortDate(steps[index].since),
            lines: [
              ChartLegendItem(
                color: _taxRateColor,
                label: 'Tax rate',
                value: formatRatePercent(steps[index].rate),
                shape: ChartLegendShape.line,
              ),
            ],
          ),
      series: [
        StepLineSeries<TaxRateStep, DateTime>(
          dataSource: steps,
          xValueMapper: (step, _) => step.since,
          yValueMapper: (step, _) => step.rate,
          animationDuration: 0,
          color: _taxRateColor,
          width: TimeSeriesChart.lineWidth,
        ),
      ],
    );
  }
}
