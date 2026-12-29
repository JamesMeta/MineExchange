import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/chart_legend_item.dart';
import 'package:economycraft/common_widgets/chart_tooltip_card.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/chart_skeleton.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_range_bar.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// The GDP of every colony added together, over a selectable range of time.
class CombinedGdpCard extends StatefulWidget {
  /// One point per day, oldest first, or null if it could not be loaded.
  final Future<List<PriceVsTime>?> historyFuture;

  const CombinedGdpCard({super.key, required this.historyFuture});

  @override
  State<CombinedGdpCard> createState() => _CombinedGdpCardState();
}

class _CombinedGdpCardState extends State<CombinedGdpCard> {
  static const double _chartHeight = 240;
  static const Color _gdpColor = AppColors.emeraldGreenDark;

  EconomyRange _range = EconomyRange.month;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Combined GDP of all colonies',
      icon: Icons.trending_up,
      colorTheme: AppColorThemes.emerald,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EconomyRangeBar(
            selectedRange: _range,
            onRangeChanged: (range) => setState(() => _range = range),
          ),
          const SizedBox(height: 12),
          EconomyCardBody<List<PriceVsTime>>(
            future: widget.historyFuture,
            skeleton: const SkeletonShimmer(
              child: ChartSkeleton(chartHeight: _chartHeight),
            ),
            builder: (context, history) => _buildContent(_inRange(history)),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(List<PriceVsTime> history) {
    if (history.length < 2) {
      return const DashboardEmptyState(
        icon: Icons.show_chart,
        message: 'Not enough history yet. GDP is recorded daily.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ChartLegendItem(
          color: _gdpColor,
          label: 'Goods sold over the previous 7 days',
          shape: ChartLegendShape.line,
        ),
        const SizedBox(height: 12),
        _buildChart(history),
      ],
    );
  }

  Widget _buildChart(List<PriceVsTime> history) {
    return TimeSeriesChart(
      height: _chartHeight,
      formatValue: formatCompactCurrency,
      start: _range.startDay ?? history.first.time,
      end: DateTime.now(),
      minValue: 0,
      tooltipFor: (index) => _tooltipFor(history[index]),
      series: [
        AreaSeries<PriceVsTime, DateTime>(
          dataSource: history,
          xValueMapper: (point, _) => point.time,
          yValueMapper: (point, _) => point.price,
          animationDuration: 0,
          color: _gdpColor.withValues(alpha: 0.1),
          borderColor: _gdpColor,
          borderWidth: TimeSeriesChart.lineWidth,
          borderDrawMode: BorderDrawMode.top,
        ),
      ],
    );
  }

  ChartTooltipContent _tooltipFor(PriceVsTime point) {
    return ChartTooltipContent(
      title: formatShortDate(point.time),
      lines: [
        ChartLegendItem(
          color: _gdpColor,
          label: 'Combined GDP',
          value: formatWholeCurrency(point.price),
          shape: ChartLegendShape.line,
        ),
      ],
    );
  }

  List<PriceVsTime> _inRange(List<PriceVsTime> history) {
    final startDay = _range.startDay;
    if (startDay == null) return history;
    return history
        .where((point) => !economyDay(point.time).isBefore(startDay))
        .toList();
  }
}
