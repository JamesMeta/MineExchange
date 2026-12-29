import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_activity_tile.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_event_tile.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

typedef ColonyActivity =
    ({List<ReputationEvent> reputation, List<ColonyPolicyEvent> policy});

/// The colony's latest reputation and policy changes in one list.
class RecentActivityCard extends StatelessWidget {
  static const int _entryCount = 8;

  final Future<ColonyActivity?> activityFuture;

  const RecentActivityCard({super.key, required this.activityFuture});

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Recent activity',
      icon: Icons.history,
      colorTheme: AppColorThemes.lapis,
      child: EconomyCardBody<ColonyActivity>(
        future: activityFuture,
        skeleton: const SkeletonShimmer(
          child: ListSkeleton(rowCount: 5, rowHeight: 57, avatarSize: 36),
        ),
        builder: (context, activity) {
          final tiles = _buildLatestTiles(activity);
          if (tiles.isEmpty) {
            return const Text(
              'No reputation or policy changes in the last 30 days.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, tile) in tiles.indexed) ...[
                if (index > 0)
                  const Divider(height: 1, color: AppColors.divider),
                tile,
              ],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildLatestTiles(ColonyActivity activity) {
    final entries = <({DateTime time, Widget tile})>[
      for (final event in activity.reputation)
        (time: event.createdAt, tile: _buildReputationTile(event)),
      for (final event in activity.policy)
        (time: event.createdAt, tile: PolicyEventTile(event: event)),
    ]..sort((a, b) => b.time.compareTo(a.time));
    return [for (final entry in entries.take(_entryCount)) entry.tile];
  }

  Widget _buildReputationTile(ReputationEvent event) {
    return ColonyActivityTile(
      icon: event.category.icon,
      colorTheme:
          event.isPositive ? AppColorThemes.emerald : AppColorThemes.error,
      description: 'Reputation ${event.deltaLabel}: ${event.summary}',
      happenedAt: event.createdAt,
    );
  }
}
