import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:flutter/material.dart';

/// Stands in for a list of names, each with a figure on the right. Goes in a
/// [SkeletonShimmer].
class ListSkeleton extends StatelessWidget {
  static const double _textHeight = 14;

  final int rowCount;
  final double rowHeight;

  /// Size of the picture before each name, or null for none.
  final double? avatarSize;

  /// Adds a second, smaller line under each name.
  final bool hasSubtitle;

  const ListSkeleton({
    super.key,
    required this.rowCount,
    required this.rowHeight,
    this.avatarSize,
    this.hasSubtitle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < rowCount; row++)
          SizedBox(height: rowHeight, child: _buildRow()),
      ],
    );
  }

  Widget _buildRow() {
    return Row(
      children: [
        if (avatarSize case final size?) ...[
          SkeletonBox(width: size, height: size, borderRadius: 8),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLine(widthFactor: 0.6, height: _textHeight),
              if (hasSubtitle) ...[
                const SizedBox(height: 6),
                _buildLine(widthFactor: 0.4, height: 10),
              ],
            ],
          ),
        ),
        const SkeletonBox(width: 48, height: _textHeight),
      ],
    );
  }

  Widget _buildLine({required double widthFactor, required double height}) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: SkeletonBox(height: height),
    );
  }
}
