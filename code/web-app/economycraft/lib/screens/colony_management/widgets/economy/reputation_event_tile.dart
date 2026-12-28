import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One reputation change in the feed beside the chart.
class ReputationEventTile extends StatelessWidget {
  /// Fixed so the feed can scroll straight to an event.
  static const double height = 58;

  final ReputationEvent event;
  final bool isSelected;
  final VoidCallback onTap;

  const ReputationEventTile({
    super.key,
    required this.event,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.warningAmberLight : AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Tooltip(
                message: event.category.label,
                child: Icon(
                  event.category.icon,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tooltip(
                      message: event.summary,
                      child: Text(
                        event.summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatShortDate(event.createdAt.toLocal())} · '
                      'reputation ${event.reputationAfter}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                event.deltaLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color:
                      event.isPositive
                          ? AppColors.emeraldGreenDark
                          : AppColors.errorRedDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
