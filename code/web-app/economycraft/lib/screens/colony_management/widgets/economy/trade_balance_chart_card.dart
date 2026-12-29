import 'package:economycraft/classes/colony_trade_summary.dart';
import 'package:economycraft/classes/day_buckets.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';
import 'package:economycraft/common_widgets/chart_legend_item.dart';
import 'package:economycraft/common_widgets/chart_tooltip_card.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_balance_skeleton.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_colors.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

typedef TradeChartData = ({EconomyRange range, List<ColonyTradeEntry> entries});

/// Exports and imports over time with the net balance, the items behind it,
/// and the way into the per-item breakdown.
class TradeBalanceChartCard extends StatelessWidget {
  static const int _topItemCount = 3;

  final Future<TradeChartData?> dataFuture;
  final VoidCallback onViewByItem;

  const TradeBalanceChartCard({
    super.key,
    required this.dataFuture,
    required this.onViewByItem,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Trade balance',
      icon: Icons.swap_horiz,
      colorTheme: AppColorThemes.lapis,
      actionLabel: 'View trade by item',
      onActionPressed: onViewByItem,
      child: EconomyCardBody<TradeChartData>(
        future: dataFuture,
        skeleton: const TradeBalanceSkeleton(),
        builder: (context, data) {
          if (data.entries.isEmpty) {
            return const DashboardEmptyState(
              icon: Icons.swap_horiz,
              message:
                  'No trade with other colonies in this range. Orders count '
                  'once the buyer has received them.',
            );
          }
          return _buildContent(data);
        },
      ),
    );
  }

  Widget _buildContent(TradeChartData data) {
    final buckets = DayBuckets.forRange(
      data.range,
      dataDays: data.entries.map((entry) => entry.day),
      lastDay: economyToday(),
    );
    final totals = TradeTotals.of(data.entries);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLegend(totals, buckets),
        const SizedBox(height: 12),
        _buildChart(TradeTotals.perBucket(data.entries, buckets), buckets),
        const SizedBox(height: 16),
        _buildTopItems(TradeItemSummary.groupByItem(data.entries)),
        const Divider(height: 28, color: AppColors.divider),
        _buildTariffsFaced(totals),
      ],
    );
  }

  // ── Chart ──────────────────────────────────────────────────────────────────

  Widget _buildLegend(TradeTotals totals, DayBuckets buckets) {
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: [
        ..._buildTotalLines(totals),
        Text(
          buckets.isWeekly ? 'Weekly totals' : 'Daily totals',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  /// Used by both the legend and the tooltip.
  List<ChartLegendItem> _buildTotalLines(TradeTotals totals) {
    return [
      ChartLegendItem(
        color: TradeColors.exports,
        label: 'Exports',
        value: formatWholeCurrency(totals.exportValue),
      ),
      ChartLegendItem(
        color: TradeColors.imports,
        label: 'Imports',
        value: formatWholeCurrency(totals.importValue),
      ),
      ChartLegendItem(
        color: TradeColors.balance,
        label: 'Balance',
        value: formatSignedCurrency(totals.balance),
        shape: ChartLegendShape.line,
      ),
    ];
  }

  /// Exports rise above zero and imports drop below it.
  Widget _buildChart(List<TradeTotals> totals, DayBuckets buckets) {
    final indices = List.generate(buckets.length, (index) => index);
    DateTime dayOf(int index, int _) => buckets.endOf(index);

    return TimeSeriesChart(
      height: 220,
      formatValue: formatCompactCurrency,
      start: buckets.axisStart,
      end: buckets.axisEnd,
      tooltipFor:
          (index) => ChartTooltipContent(
            title: buckets.labelOf(index),
            lines: _buildTotalLines(totals[index]),
          ),
      series: [
        StackedColumnSeries<int, DateTime>(
          dataSource: indices,
          xValueMapper: dayOf,
          yValueMapper: (index, _) => totals[index].exportValue,
          animationDuration: 0,
          color: TradeColors.exports,
          width: 0.7,
          borderColor: AppColors.surfaceWhite,
          borderWidth: 1,
        ),
        StackedColumnSeries<int, DateTime>(
          dataSource: indices,
          xValueMapper: dayOf,
          yValueMapper: (index, _) => -totals[index].importValue,
          animationDuration: 0,
          color: TradeColors.imports,
          width: 0.7,
          borderColor: AppColors.surfaceWhite,
          borderWidth: 1,
        ),
        LineSeries<int, DateTime>(
          dataSource: indices,
          xValueMapper: dayOf,
          yValueMapper: (index, _) => totals[index].balance,
          animationDuration: 0,
          color: TradeColors.balance,
          width: TimeSeriesChart.lineWidth,
        ),
      ],
    );
  }

  // ── Items and tariffs ──────────────────────────────────────────────────────

  Widget _buildTopItems(List<TradeItemSummary> items) {
    items.sort((a, b) => b.totals.balance.compareTo(a.totals.balance));
    final surpluses =
        items
            .where((item) => item.totals.balance > 0)
            .take(_topItemCount)
            .toList();
    final deficits =
        items.reversed
            .where((item) => item.totals.balance < 0)
            .take(_topItemCount)
            .toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildItemList('Biggest surpluses', surpluses)),
        const SizedBox(width: 20),
        Expanded(child: _buildItemList('Biggest deficits', deficits)),
      ],
    );
  }

  Widget _buildItemList(String title, List<TradeItemSummary> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Text('None', style: TextStyle(color: AppColors.textMuted)),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                MarketProductAvatar(
                  showLoadingSpinner: false,
                  imageUrl: item.avatarUrl,
                  size: 32,
                  borderRadius: 8,
                  backgroundColor: AppColors.surfaceMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(item.name, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 8),
                Text(
                  formatSignedCurrency(item.totals.balance),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTariffsFaced(TradeTotals totals) {
    return Row(
      children: [
        const Icon(
          Icons.block_outlined,
          size: 18,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Tariffs your exports faced',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        Text(
          formatWholeCurrency(totals.exportTariffs),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
