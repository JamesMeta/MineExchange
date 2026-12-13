import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Centered icon + message used when a dashboard block has nothing to show
/// or its data failed to load.
class DashboardEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final bool isError;

  const DashboardEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.isError = false,
  });

  const DashboardEmptyState.error({
    super.key,
    this.message = 'Could not load this data.',
  }) : icon = Icons.error_outline,
       isError = true;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.errorRedDark : AppColors.textMuted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: color),
          ),
        ],
      ),
    );
  }
}
