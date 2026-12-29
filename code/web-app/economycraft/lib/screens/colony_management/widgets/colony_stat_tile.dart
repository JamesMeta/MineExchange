import 'package:economycraft/common_widgets/change_indicator.dart';
import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One labelled figure in a row of the colony's stats.
class ColonyStatTile extends StatelessWidget {
  static const double _valueFontSize = 20;

  final String label;
  final String value;

  /// Shows a placeholder instead of [value] until it is known.
  final bool isLoading;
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
    this.isLoading = false,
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
              _buildFade(isLoading ? _buildPlaceholder() : _buildValue()),
              _buildFade(change ?? const SizedBox.shrink()),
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

  Widget _buildValue() {
    return Text(
      value,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: _valueFontSize,
        fontWeight: FontWeight.bold,
        color: colorTheme.dark,
      ),
    );
  }

  /// Sits on an invisible line of the value's text, so the tile is already
  /// its final height.
  Widget _buildPlaceholder() {
    return SkeletonShimmer(
      baseColor: colorTheme.dark.withValues(alpha: 0.15),
      child: const Stack(
        alignment: Alignment.centerLeft,
        children: [
          Text(
            ' ',
            style: TextStyle(
              fontSize: _valueFontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          SkeletonBox(width: 90, height: 18),
        ],
      ),
    );
  }

  /// Fades between different kinds of widget; new text alone doesn't fade.
  Widget _buildFade(Widget child) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      layoutBuilder:
          (currentChild, previousChildren) => Stack(
            alignment: Alignment.centerLeft,
            children: [
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          ),
      child: child,
    );
  }
}
