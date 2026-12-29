import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Small label for a citizen's role: Owner, Player, or an AI citizen's job.
class CitizenRoleBadge extends StatelessWidget {
  final bool isOwner;
  final bool isAi;

  /// The AI citizen's job, if known.
  final String? jobName;

  const CitizenRoleBadge({
    super.key,
    required this.isOwner,
    required this.isAi,
    this.jobName,
  });

  @override
  Widget build(BuildContext context) {
    final (label, icon, colorTheme) = switch ((isOwner, isAi)) {
      (true, _) => ('Owner', Icons.workspace_premium, AppColorThemes.warning),
      (_, true) => (
        jobName ?? 'AI',
        Icons.smart_toy_outlined,
        AppColorThemes.lapis,
      ),
      _ => ('Player', Icons.person_outline, AppColorThemes.emerald),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colorTheme.light,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: colorTheme.dark),
          const SizedBox(width: 3),
          Text(label, style: TextStyle(fontSize: 11, color: colorTheme.dark)),
        ],
      ),
    );
  }
}
