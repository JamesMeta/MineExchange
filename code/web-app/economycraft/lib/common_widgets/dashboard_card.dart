import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Shared shell for every dashboard block: header with icon, title and an
/// optional action link, followed by the block's content.
class DashboardCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final AppColorTheme colorTheme;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onActionPressed;

  /// Multiplies the card's padding, header icon and title size. 1.0 is the
  /// dashboard default.
  final double scale;

  const DashboardCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.colorTheme = AppColorThemes.diamond,
    this.actionLabel,
    this.onActionPressed,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16 * scale),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowMedium,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [_buildHeader(), SizedBox(height: 12 * scale), child],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8 * scale),
          decoration: BoxDecoration(
            color: colorTheme.light,
            borderRadius: BorderRadius.circular(10 * scale),
          ),
          child: Icon(icon, size: 20 * scale, color: colorTheme.dark),
        ),
        SizedBox(width: 10 * scale),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (actionLabel != null && onActionPressed != null)
          TextButton(
            onPressed: onActionPressed,
            style: TextButton.styleFrom(
              foregroundColor: colorTheme.dark,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionLabel!, style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward, size: 14),
              ],
            ),
          ),
      ],
    );
  }
}
