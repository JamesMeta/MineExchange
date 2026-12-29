import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Stands in for the citizens table while the citizens load.
class CitizensTableSkeleton extends StatelessWidget {
  /// The heights a [DataTable] gives its heading and rows.
  static const double _headingHeight = 56;
  static const double _rowHeight = 48;

  const CitizensTableSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowMedium,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      // Scrollable only so a short window cuts it off instead of overflowing.
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            Container(
              height: _headingHeight,
              color: AppColors.headerBackground,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: SkeletonShimmer(
                child: ListSkeleton(rowCount: 8, rowHeight: _rowHeight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
