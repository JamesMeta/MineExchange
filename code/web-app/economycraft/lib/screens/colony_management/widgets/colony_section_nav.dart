import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// List of colony sections: a vertical side nav on wide screens, a
/// horizontally scrolling strip on narrow ones.
class ColonySectionNav extends StatelessWidget {
  final ColonySection selectedSection;
  final ValueChanged<ColonySection> onSectionSelected;
  final Axis axis;

  const ColonySectionNav({
    super.key,
    required this.selectedSection,
    required this.onSectionSelected,
    this.axis = Axis.vertical,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final section in ColonySection.values) _buildItem(section),
    ];

    return Container(
      padding: const EdgeInsets.all(8),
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
      child:
          axis == Axis.vertical
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: items,
              )
              : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: items),
              ),
    );
  }

  Widget _buildItem(ColonySection section) {
    final isSelected = section == selectedSection;
    final foreground =
        isSelected ? AppColors.diamondBlueDark : AppColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: isSelected ? AppColors.diamondBlueLight : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onSectionSelected(section),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(section.icon, size: 22, color: foreground),
                const SizedBox(width: 12),
                Text(
                  section.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
