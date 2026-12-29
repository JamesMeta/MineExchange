import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/common_widgets/chart_legend_item.dart';
import 'package:economycraft/common_widgets/chart_tooltip_card.dart';
import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// The owner's and the citizens' debt over time. Days it wasn't recorded are
/// left out instead of drawn as $0.
class DebtHistoryChart extends StatelessWidget {
  final List<ColonyHistoryEntry> history;
  final Color ownerColor;
  final Color citizenColor;

  const DebtHistoryChart({
    super.key,
    required this.history,
    required this.ownerColor,
    required this.citizenColor,
  });

  @override
  Widget build(BuildContext context) {
    final recorded = [
      for (final entry in history)
        if (entry.ownerDebt != null || entry.citizenDebt != null) entry,
    ];
    if (recorded.length < 2) {
      return const DashboardEmptyState(
        icon: Icons.show_chart,
        message: 'Not enough history yet. Debt is recorded daily.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(spacing: 16, runSpacing: 6, children: _buildLines(null)),
        const SizedBox(height: 12),
        TimeSeriesChart(
          height: 200,
          formatValue: formatCompactCurrency,
          start: recorded.first.recordedAt,
          end: recorded.last.recordedAt,
          minValue: 0,
          tooltipFor:
              (index) => ChartTooltipContent(
                title: formatShortDate(recorded[index].recordedAt),
                lines: _buildLines(recorded[index]),
              ),
          series: [
            _buildSeries(recorded, ownerColor, (entry) => entry.ownerDebt),
            _buildSeries(recorded, citizenColor, (entry) => entry.citizenDebt),
          ],
        ),
      ],
    );
  }

  /// The legend, or the tooltip's figures when given an [entry].
  List<ChartLegendItem> _buildLines(ColonyHistoryEntry? entry) {
    String? valueOf(double? debt) {
      if (entry == null) return null;
      return debt == null ? 'Not recorded' : formatWholeCurrency(debt);
    }

    return [
      ChartLegendItem(
        color: ownerColor,
        label: 'Colony debt',
        value: valueOf(entry?.ownerDebt),
        shape: ChartLegendShape.line,
      ),
      ChartLegendItem(
        color: citizenColor,
        label: 'Citizen debt',
        value: valueOf(entry?.citizenDebt),
        shape: ChartLegendShape.line,
      ),
    ];
  }

  LineSeries<ColonyHistoryEntry, DateTime> _buildSeries(
    List<ColonyHistoryEntry> recorded,
    Color color,
    double? Function(ColonyHistoryEntry entry) debtOf,
  ) {
    return LineSeries<ColonyHistoryEntry, DateTime>(
      dataSource: recorded,
      xValueMapper: (entry, _) => entry.recordedAt,
      yValueMapper: (entry, _) => debtOf(entry),
      animationDuration: 0,
      color: color,
      width: TimeSeriesChart.lineWidth,
    );
  }
}
