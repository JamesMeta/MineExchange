import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:flutter/material.dart';

/// Stands in for the table in the trade by item dialog.
class TradeItemsSkeleton extends StatelessWidget {
  static const double _headerHeight = 35;

  const TradeItemsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    // Scrollable only so a short dialog cuts it off instead of overflowing.
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(10, _headerHeight, 10, 0),
      child: SkeletonShimmer(
        child: ListSkeleton(rowCount: 10, rowHeight: 53, avatarSize: 36),
      ),
    );
  }
}
