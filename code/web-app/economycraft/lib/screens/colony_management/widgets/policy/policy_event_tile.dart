import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One entry in the policy history: an icon and a sentence describing the
/// change, with when it happened.
class PolicyEventTile extends StatelessWidget {
  final ColonyPolicyEvent event;

  const PolicyEventTile({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final theme = _colorTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.light,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_icon, size: 20, color: theme.dark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              event.description,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatListingTimestamp(event.createdAt.toIso8601String()),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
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
