import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class Linegraph1Widget extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<PriceVsTime> data;
  final String? xAxisLabel;
  final String? yAxisLabel;

  /// Draw a marker on every data point. Turn off for dense series.
  final bool showMarkers;

  /// Print the value above every data point. Turn off for dense series.
  final bool showDataLabels;

  /// Color of the line and of the translucent fill beneath it.
  final Color color;

  const Linegraph1Widget({
    super.key,
    required this.title,
    this.subtitle,
    required this.data,
    this.xAxisLabel,
    this.yAxisLabel,
    this.showMarkers = true,
    this.showDataLabels = true,
    this.color = AppColors.diamondBlueDark,
  });

  @override
  Widget build(BuildContext context) {
    const lineWidth = 2.0;
    final fillGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0.02)],
    );

    return SfCartesianChart(
      title: ChartTitle(
        text: title,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      primaryXAxis: DateTimeAxis(title: AxisTitle(text: xAxisLabel ?? 'Time')),
      primaryYAxis: NumericAxis(title: AxisTitle(text: yAxisLabel ?? 'Price')),
      tooltipBehavior: TooltipBehavior(enable: true),
      series: <CartesianSeries>[
        // Area series so the region under the line is filled; only the top
        // edge is stroked, which draws the line itself.
        AreaSeries<PriceVsTime, DateTime>(
          dataSource: data,
          xValueMapper: (PriceVsTime data, _) => data.time,
          yValueMapper: (PriceVsTime data, _) => data.price,
          name: subtitle ?? 'Price',
          color: color,
          gradient: fillGradient,
          borderColor: color,
          borderWidth: lineWidth,
          borderDrawMode: BorderDrawMode.top,
          markerSettings: MarkerSettings(
            isVisible: showMarkers,
            color: AppColors.surfaceWhite,
            borderColor: color,
          ),
          dataLabelSettings: DataLabelSettings(
            isVisible: showDataLabels,
            labelPosition: ChartDataLabelPosition.outside,
          ),
        ),
      ],
    );
  }
}
