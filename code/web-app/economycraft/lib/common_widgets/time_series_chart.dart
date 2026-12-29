import 'dart:math' as math;

import 'package:economycraft/common_widgets/chart_tooltip_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// A chart over time with the app's axes, gridlines and hover tooltip. The
/// caller supplies the series.
///
/// Hovering shows one tooltip for the nearest point. Series that should be
/// skipped, such as event markers, set `enableTrackball: false`.
class TimeSeriesChart extends StatefulWidget {
  static const double lineWidth = 2;

  final List<CartesianSeries<dynamic, DateTime>> series;
  final double height;
  final String Function(double value) formatValue;

  /// What the tooltip says about the point at an index of the series' data.
  final ChartTooltipContent Function(int pointIndex) tooltipFor;

  final DateTime start;
  final DateTime end;
  final double? minValue;
  final double? maxValue;

  /// Shaded stretches of time behind the series.
  final List<PlotBand> timeBands;

  /// Called with the point nearest to a tap anywhere on the chart.
  final ValueChanged<int>? onPointTap;

  const TimeSeriesChart({
    super.key,
    required this.series,
    required this.formatValue,
    required this.tooltipFor,
    this.height = 260,
    required this.start,
    required this.end,
    this.minValue,
    this.maxValue,
    this.timeBands = const [],
    this.onPointTap,
  });

  @override
  State<TimeSeriesChart> createState() => _TimeSeriesChartState();
}

class _TimeSeriesChartState extends State<TimeSeriesChart> {
  /// Fixed so charts stacked above each other line up.
  static const double _valueLabelsWidth = 56;
  static const double _shortChartHeight = 140;
  static const int _maxDateLabels = 8;
  static const _axisLabelStyle = TextStyle(
    fontSize: 12,
    color: AppColors.textSecondary,
  );

  /// The point the tooltip is on, which is the one a tap picks.
  int? _activePointIndex;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: SfCartesianChart(
        margin: const EdgeInsets.only(top: 8, right: 8),
        plotAreaBorderWidth: 0,
        primaryXAxis: DateTimeAxis(
          minimum: widget.start,
          maximum: widget.end,
          plotBands: widget.timeBands,
          majorGridLines: const MajorGridLines(width: 0),
          majorTickLines: const MajorTickLines(size: 0),
          axisLine: const AxisLine(color: AppColors.border),
          labelStyle: _axisLabelStyle,
          labelIntersectAction: AxisLabelIntersectAction.hide,
          edgeLabelPlacement: EdgeLabelPlacement.shift,
          intervalType: DateTimeIntervalType.days,
          interval: _daysPerLabel,
          dateFormat: DateFormat('MMM d'),
        ),
        primaryYAxis: NumericAxis(
          minimum: widget.minValue,
          maximum: widget.maxValue,
          maximumLabels: widget.height < _shortChartHeight ? 6 : 3,
          labelsExtent: _valueLabelsWidth,
          majorGridLines: const MajorGridLines(color: AppColors.divider),
          majorTickLines: const MajorTickLines(size: 0),
          axisLine: const AxisLine(width: 0),
          labelStyle: _axisLabelStyle,
          axisLabelFormatter:
              (details) => ChartAxisLabel(
                widget.formatValue(details.value.toDouble()),
                details.textStyle,
              ),
        ),
        trackballBehavior: TrackballBehavior(
          enable: true,
          activationMode: ActivationMode.singleTap,
          tooltipDisplayMode: TrackballDisplayMode.groupAllPoints,
          lineColor: AppColors.borderStrong,
          lineWidth: 1,
          builder: _buildTooltip,
        ),
        onChartTouchInteractionUp: (_) => _handleTap(),
        series: widget.series,
      ),
    );
  }

  /// Whole days between date labels, so short ranges don't repeat a date.
  double get _daysPerLabel {
    final days = widget.end.difference(widget.start).inHours / 24;
    return math.max(1, (days / _maxDateLabels).ceil()).toDouble();
  }

  void _handleTap() {
    final index = _activePointIndex;
    if (index != null) widget.onPointTap?.call(index);
  }

  Widget _buildTooltip(BuildContext context, TrackballDetails details) {
    final indices = details.groupingModeInfo?.currentPointIndices;
    final pointIndex =
        indices == null || indices.isEmpty ? details.pointIndex : indices.first;
    if (pointIndex == null) return const SizedBox.shrink();
    _activePointIndex = pointIndex;
    return ChartTooltipCard(content: widget.tooltipFor(pointIndex));
  }
}
