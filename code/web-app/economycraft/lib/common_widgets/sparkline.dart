import 'dart:math' as math;

import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

typedef SparklinePoint = ({DateTime time, double value});

/// A bare line showing the shape of a trend, without axes or a tooltip. Put
/// the figures that matter beside it.
class Sparkline extends StatelessWidget {
  /// Space above and below the line, as a fraction of its range.
  static const double _verticalPadding = 0.1;

  /// Must not be empty.
  final List<SparklinePoint> points;
  final Color color;
  final double height;

  /// Holds each value until the next point instead of sloping towards it.
  final bool isStepped;

  const Sparkline({
    super.key,
    required this.points,
    required this.color,
    this.height = 56,
    this.isStepped = false,
  });

  @override
  Widget build(BuildContext context) {
    final values = points.map((point) => point.value);
    final lowest = values.reduce(math.min);
    final highest = values.reduce(math.max);
    // A flat line still needs a range, so that it sits in the middle.
    final padding =
        highest == lowest ? 1.0 : (highest - lowest) * _verticalPadding;

    return SizedBox(
      height: height,
      child: SfCartesianChart(
        margin: EdgeInsets.zero,
        plotAreaBorderWidth: 0,
        primaryXAxis: const DateTimeAxis(isVisible: false),
        primaryYAxis: NumericAxis(
          isVisible: false,
          minimum: lowest - padding,
          maximum: highest + padding,
        ),
        series: [isStepped ? _buildSteps() : _buildLine()],
      ),
    );
  }

  CartesianSeries<SparklinePoint, DateTime> _buildLine() {
    return LineSeries(
      dataSource: points,
      xValueMapper: (point, _) => point.time,
      yValueMapper: (point, _) => point.value,
      animationDuration: 0,
      color: color,
      width: TimeSeriesChart.lineWidth,
    );
  }

  CartesianSeries<SparklinePoint, DateTime> _buildSteps() {
    return StepLineSeries(
      dataSource: points,
      xValueMapper: (point, _) => point.time,
      yValueMapper: (point, _) => point.value,
      animationDuration: 0,
      color: color,
      width: TimeSeriesChart.lineWidth,
    );
  }
}
