import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Stands in for a [DebtMetricPanel], inside the same frame.
class DebtPanelSkeleton extends StatelessWidget {
  /// How many lines of detail the panel lists under its total.
  final int detailCount;

  const DebtPanelSkeleton({super.key, required this.detailCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: SkeletonShimmer(
        baseColor: AppColors.borderSubtle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBox(width: 110, height: 20),
            const SizedBox(height: 8),
            const SkeletonBox(width: 200, height: 14),
            const SizedBox(height: 16),
            const SkeletonBox(width: 120, height: 30),
            const SizedBox(height: 6),
            const SkeletonBox(width: 160, height: 14),
            const SizedBox(height: 14),
            ListSkeleton(rowCount: detailCount, rowHeight: 25),
          ],
        ),
      ),
    );
  }
}
