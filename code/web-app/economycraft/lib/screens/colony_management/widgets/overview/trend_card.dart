import 'package:economycraft/common_widgets/sparkline.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// What a trend card shows. Fewer than two [points] means there isn't enough
/// history to draw.
typedef TrendData =
    ({String value, String caption, List<SparklinePoint> points});

/// One figure's last 30 days as a headline and a small line. Tapping it
/// opens the full chart.
class TrendCard extends StatelessWidget {
  static const double _contentHeight = 116;

  final String title;
  final Color color;
  final bool isStepped;
  final Future<TrendData?> dataFuture;
  final VoidCallback onTap;

  const TrendCard({
    super.key,
    required this.title,
    required this.color,
    required this.dataFuture,
    required this.onTap,
    this.isStepped = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surfaceWhite,
      elevation: 3,
      shadowColor: AppColors.shadowMedium,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: _contentHeight,
                child: EconomyCardBody<TrendData>(
                  future: dataFuture,
                  fillsHeight: true,
                  skeleton: const DashboardLoadingPlaceholder(
                    height: _contentHeight,
                  ),
                  builder: (context, data) => _buildContent(data),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(TrendData data) {
    if (data.points.length < 2) {
      return const Center(
        child: Text(
          'Not enough history yet',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          data.value,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          data.caption,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const Spacer(),
        // The chart would otherwise take the tap meant for the card.
        IgnorePointer(
          child: Sparkline(
            points: data.points,
            color: color,
            isStepped: isStepped,
          ),
        ),
      ],
    );
  }
}
