import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_activity_tile.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One entry in the policy history: an icon and a sentence describing the
/// change, with when it happened.
class PolicyEventTile extends StatelessWidget {
  final ColonyPolicyEvent event;

  const PolicyEventTile({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    return ColonyActivityTile(
      icon: _icon,
      colorTheme: _colorTheme,
      description: event.description,
      happenedAt: event.createdAt,
    );
  }

  // ── Look ───────────────────────────────────────────────────────────────────

  IconData get _icon {
    final type = event.eventType;
    if (type == PolicyEventType.taxRate) return Icons.percent;
    if (type.isTariff) return Icons.block_outlined;
    if (type.isAdCampaign) return Icons.campaign_outlined;
    if (type == PolicyEventType.citizenDebtReduced) {
      return Icons.volunteer_activism_outlined;
    }
    return Icons.history;
  }

  AppColorTheme get _colorTheme {
    final type = event.eventType;
    if (type == PolicyEventType.taxRate) return AppColorThemes.diamond;
    if (type.isTariff) return AppColorThemes.warning;
    if (type.isAdCampaign) return AppColorThemes.emerald;
    return AppColorThemes.lapis;
  }
}
