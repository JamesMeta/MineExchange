import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Chips to pick a date range, with an optional refresh button.
class EconomyRangeBar extends StatelessWidget {
  final EconomyRange selectedRange;
  final ValueChanged<EconomyRange> onRangeChanged;
  final VoidCallback? onRefresh;

  const EconomyRangeBar({
    super.key,
    required this.selectedRange,
    required this.onRangeChanged,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final range in EconomyRange.values) _buildChip(range),
        if (onRefresh != null)
          IconButton(
            onPressed: onRefresh,
            tooltip: 'Refresh economy data',
            icon: const Icon(Icons.refresh, color: AppColors.diamondBlueDark),
          ),
      ],
    );
  }

  Widget _buildChip(EconomyRange range) {
    final isSelected = range == selectedRange;
    return ChoiceChip(
      label: Text(range.label),
      selected: isSelected,
      onSelected: (_) => onRangeChanged(range),
      selectedColor: AppColors.diamondBlueLight,
      backgroundColor: AppColors.surfaceWhite,
      side: BorderSide(
        color: isSelected ? AppColors.diamondBlueDark : AppColors.border,
      ),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.diamondBlueDark : AppColors.textPrimary,
      ),
    );
  }
}
