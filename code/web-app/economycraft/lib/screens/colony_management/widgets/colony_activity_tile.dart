import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One change in a colony's history: an icon, a sentence and when it
/// happened.
class ColonyActivityTile extends StatelessWidget {
  final IconData icon;
  final AppColorTheme colorTheme;
  final String description;
  final DateTime happenedAt;

  const ColonyActivityTile({
    super.key,
    required this.icon,
    required this.colorTheme,
    required this.description,
    required this.happenedAt,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colorTheme.light,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: colorTheme.dark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatListingTimestamp(happenedAt.toIso8601String()),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
