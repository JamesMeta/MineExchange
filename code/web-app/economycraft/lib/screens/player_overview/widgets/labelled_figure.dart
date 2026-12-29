import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// A figure under a small label, aligned to the right.
class LabelledFigure extends StatelessWidget {
  final String label;
  final String value;
  final double valueSize;
  final Color color;

  const LabelledFigure({
    super.key,
    required this.label,
    required this.value,
    this.valueSize = 15,
    this.color = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        // Shrinks long amounts instead of wrapping them.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: valueSize,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
