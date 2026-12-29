import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/chart_skeleton.dart';
import 'package:flutter/material.dart';

/// Stands in for the trade chart, the items behind it and the tariffs faced.
class TradeBalanceSkeleton extends StatelessWidget {
  const TradeBalanceSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SkeletonShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChartSkeleton(chartHeight: 220, hasBars: true),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _ItemListSkeleton()),
              SizedBox(width: 20),
              Expanded(child: _ItemListSkeleton()),
            ],
          ),
          SizedBox(height: 34),
          SkeletonBox(height: 20),
        ],
      ),
    );
  }
}

class _ItemListSkeleton extends StatelessWidget {
  const _ItemListSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(width: 100, height: 14),
        SizedBox(height: 8),
        ListSkeleton(rowCount: 3, rowHeight: 40, avatarSize: 32),
      ],
    );
  }
}
