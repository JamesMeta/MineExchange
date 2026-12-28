import 'package:economycraft/common_widgets/change_indicator.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One labelled figure in the colony header's stat strip.
class ColonyStatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final AppColorTheme colorTheme;

  /// Shown beside the value, e.g. how it moved over a week.
  final ChangeIndicator? change;

  /// Small print under the value.
  final String? caption;

  const ColonyStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.colorTheme,
    this.change,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorTheme.light,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: colorTheme.dark),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Wraps so a narrow tile never cuts the value short to fit the change.
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorTheme.dark,
                ),
              ),
              if (change != null) change!,
            ],
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(
              caption!,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
