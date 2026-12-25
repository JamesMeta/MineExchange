import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Stand-in for a section that hasn't been built yet, listing what it will
/// contain.
class ColonySectionPlaceholder extends StatelessWidget {
  final ColonySection section;

  const ColonySectionPlaceholder({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: DashboardCard(
        title: section.label,
        icon: section.icon,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Coming soon',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            for (final item in section.plannedContent)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: AppColors.diamondBlueDark,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
