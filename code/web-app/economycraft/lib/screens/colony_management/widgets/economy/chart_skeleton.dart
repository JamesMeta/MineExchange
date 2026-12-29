import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:flutter/material.dart';

/// Stands in for a legend with a chart under it. Goes in a [SkeletonShimmer].
class ChartSkeleton extends StatelessWidget {
  static const double _legendGap = 12;
  static const double _barGap = 8;

  /// Bar heights as fractions of the chart, repeated across it.
  static const List<double> _barHeights = [
    0.45, 0.6, 0.4, 0.75, 0.55, 0.85, 0.65, 0.5, 0.7, 0.9, 0.6, 0.8, //
  ];

  final double chartHeight;
  final double legendHeight;

  /// Draws columns rather than one block.
  final bool hasBars;

  const ChartSkeleton({
    super.key,
    required this.chartHeight,
    this.legendHeight = 18,
    this.hasBars = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLegend(),
        const SizedBox(height: _legendGap),
        SizedBox(
          height: chartHeight,
          child:
              hasBars
                  ? _buildBars()
                  : SkeletonBox(height: chartHeight, borderRadius: 10),
        ),
      ],
    );
  }

  Widget _buildLegend() {
    return Row(
      children: [
        for (final width in const [90.0, 70.0, 110.0]) ...[
          Flexible(child: SkeletonBox(width: width, height: legendHeight)),
          const SizedBox(width: 14),
        ],
      ],
    );
  }

  Widget _buildBars() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (index, fraction) in _barHeights.indexed) ...[
          if (index > 0) const SizedBox(width: _barGap),
          Expanded(
            child: SkeletonBox(height: chartHeight * fraction, borderRadius: 4),
          ),
        ],
      ],
    );
  }
}
