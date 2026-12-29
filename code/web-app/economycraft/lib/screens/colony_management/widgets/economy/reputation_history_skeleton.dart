import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/reputation_event_tile.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/reputation_history_view.dart';
import 'package:flutter/material.dart';

/// Stands in for [ReputationHistoryView], with the same layout.
class ReputationHistorySkeleton extends StatelessWidget {
  static const _chart = SkeletonBox(
    height: ReputationHistoryView.chartHeight,
    borderRadius: 10,
  );

  const ReputationHistorySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonShimmer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth <
              ReputationHistoryView.wideLayoutBreakpoint) {
            return Column(
              children: [_chart, const SizedBox(height: 16), _buildFeed()],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(flex: 2, child: _chart),
              const SizedBox(width: 20),
              Expanded(child: _buildFeed()),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFeed() {
    const rowCount =
        ReputationHistoryView.feedHeight ~/ ReputationEventTile.height;
    return const Column(
      children: [
        SkeletonBox(height: 32, borderRadius: 8),
        SizedBox(height: 10),
        SizedBox(
          height: ReputationHistoryView.feedHeight,
          child: Align(
            alignment: Alignment.topCenter,
            child: ListSkeleton(
              rowCount: rowCount,
              rowHeight: ReputationEventTile.height,
            ),
          ),
        ),
      ],
    );
  }
}
