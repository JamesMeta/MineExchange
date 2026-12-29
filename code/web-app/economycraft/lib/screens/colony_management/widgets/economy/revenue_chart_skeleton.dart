import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/chart_skeleton.dart';
import 'package:flutter/material.dart';

/// Stands in for the revenue chart and the tax rate strip under it.
class RevenueChartSkeleton extends StatelessWidget {
  const RevenueChartSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SkeletonShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChartSkeleton(chartHeight: 220, hasBars: true),
          SizedBox(height: 16),
          SkeletonBox(width: 60, height: 14),
          SizedBox(height: 8),
          SkeletonBox(height: 98, borderRadius: 10),
        ],
      ),
    );
  }
}
