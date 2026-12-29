import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/reputation_history_skeleton.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/reputation_history_view.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

typedef ReputationChartData =
    ({EconomyRange range, List<ReputationEvent> events});

/// Reputation over time beside the events that caused each change.
class ReputationChartCard extends StatelessWidget {
  final Future<ReputationChartData?> dataFuture;

  const ReputationChartCard({super.key, required this.dataFuture});

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Reputation',
      icon: Icons.star_outline,
      colorTheme: AppColorThemes.warning,
      child: EconomyCardBody<ReputationChartData>(
        future: dataFuture,
        skeleton: const ReputationHistorySkeleton(),
        builder: (context, data) {
          if (data.events.isEmpty) {
            return const DashboardEmptyState(
              icon: Icons.star_outline,
              message: 'Reputation didn\'t change in this range.',
            );
          }
          return ReputationHistoryView(
            range: data.range,
            newestFirst: data.events,
          );
        },
      ),
    );
  }
}
