import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// A small up or down arrow with how much a figure changed.
class ChangeIndicator extends StatelessWidget {
  /// Only its sign is used: it picks the arrow and color.
  final num change;
  final String label;

  /// What the change is measured against.
  final String tooltip;

  const ChangeIndicator({
    super.key,
    required this.change,
    required this.label,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (change) {
      > 0 => (Icons.arrow_drop_up, AppColors.emeraldGreenDark),
      < 0 => (Icons.arrow_drop_down, AppColors.errorRedDark),
      _ => (Icons.remove, AppColors.textSecondary),
    };

    return Tooltip(
      message: tooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          Text(label, style: TextStyle(fontSize: 13, color: color)),
        ],
      ),
    );
  }
}
