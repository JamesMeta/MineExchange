import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_avatar.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// List of colony sections: a vertical side nav on wide screens, topped with
/// the colony's avatar and name, or a horizontally scrolling strip on narrow
/// ones, which only has room for the avatar.
class ColonySectionNav extends StatelessWidget {
  static const double _avatarSize = 36;

  final Company colony;
  final ColonySection selectedSection;
  final ValueChanged<ColonySection> onSectionSelected;
  final Axis axis;

  const ColonySectionNav({
    super.key,
    required this.colony,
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
              // Scrolls when the window is too short for every section.
              ? SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildColonyName(),
                    const Divider(height: 13, color: AppColors.divider),
                    ...items,
                  ],
                ),
              )
              // The avatar stays in place while the sections scroll.
              : Row(
                children: [
                  Tooltip(message: colony.name, child: _buildAvatar()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: items),
                    ),
                  ),
                ],
              ),
    );
  }

  Widget _buildAvatar() {
    return ColonyAvatar(avatarUrl: colony.avatarUrl, size: _avatarSize);
  }

  Widget _buildColonyName() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          _buildAvatar(),
          const SizedBox(width: 10),
          Expanded(
            child: Tooltip(
              message: colony.name,
              child: Text(
                colony.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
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
                Flexible(
                  child: Text(
                    section.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color: foreground,
                    ),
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
