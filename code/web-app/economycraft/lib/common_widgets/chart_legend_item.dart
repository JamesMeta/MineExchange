import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

enum ChartLegendShape { square, line, diamond }

/// One legend entry: a mark in the series' color, its name and optionally a
/// figure such as its total.
class ChartLegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final String? value;
  final ChartLegendShape shape;

  const ChartLegendItem({
    super.key,
    required this.color,
    required this.label,
    this.value,
    this.shape = ChartLegendShape.square,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildMark(),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        if (value != null) ...[
          const SizedBox(width: 6),
          Text(
            value!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMark() {
    return switch (shape) {
      ChartLegendShape.square => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      ChartLegendShape.line => Container(width: 14, height: 2, color: color),
      ChartLegendShape.diamond => Transform.rotate(
        angle: 0.785398, // 45 degrees
        child: Container(width: 9, height: 9, color: color),
      ),
    };
  }
}
