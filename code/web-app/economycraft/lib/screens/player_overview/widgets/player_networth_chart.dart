import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/linegraph_1_widget.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Graph of a player's net worth over time.
class PlayerNetworthChart extends StatelessWidget {
  static const double _height = 280;

  /// Above this many points, per-point markers and value labels are hidden.
  static const int _maxLabelledPoints = 15;

  final Future<List<PriceVsTime>>? networthFuture;

  const PlayerNetworthChart({super.key, required this.networthFuture});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PriceVsTime>>(
      future: networthFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const DashboardLoadingPlaceholder(height: _height);
        }

        final history = snapshot.data ?? const <PriceVsTime>[];
        if (history.isEmpty) {
          return const DashboardEmptyState(
            icon: Icons.timeline,
            message: 'No net worth history to show.',
          );
        }

        final isSparse = history.length <= _maxLabelledPoints;
        return SizedBox(
          height: _height,
          child: Linegraph1Widget(
            title: 'Net worth over time',
            subtitle: 'Net worth',
            data: history,
            xAxisLabel: 'Date',
            yAxisLabel: 'Net worth (\$)',
            color: AppColors.emeraldGreenDark,
            showMarkers: isSparse,
            showDataLabels: isSparse,
          ),
        );
      },
    );
  }
}
