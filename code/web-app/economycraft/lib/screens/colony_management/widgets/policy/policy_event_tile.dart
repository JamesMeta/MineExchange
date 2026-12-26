import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One entry in the policy history: an icon and a sentence describing the
/// change, with when it happened.
class PolicyEventTile extends StatelessWidget {
  static final _percentFormat = NumberFormat.decimalPercentPattern(
    decimalDigits: 1,
  );
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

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
              _description,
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

  // ── Wording ────────────────────────────────────────────────────────────────

  String get _colonyName => event.targetColonyName ?? 'another colony';

  String _percent(double? rate) =>
      rate == null ? '?' : _percentFormat.format(rate);

  String _money(double? amount) =>
      amount == null ? '?' : _currencyFormat.format(amount);

  String get _description {
    final oldValue = event.oldNumber;
    final newValue = event.newNumber;

    return switch (event.eventType) {
      PolicyEventType.taxRate =>
        'Tax rate changed from ${_percent(oldValue)} to ${_percent(newValue)}',
      PolicyEventType.tariffSet =>
        'Tariff of ${_percent(newValue)} placed on $_colonyName',
      PolicyEventType.tariffChanged =>
        'Tariff on $_colonyName changed from ${_percent(oldValue)} to '
            '${_percent(newValue)}',
      PolicyEventType.tariffRemoved =>
        'Tariff of ${_percent(oldValue)} on $_colonyName removed',
      PolicyEventType.adCampaignMinor ||
      PolicyEventType.adCampaignMedium ||
      PolicyEventType.adCampaignMajor =>
        '${event.eventType.label} launched for ${_money(newValue)}',
      PolicyEventType.citizenDebtReduced =>
        'Citizen debt reduced from ${_money(oldValue)} to ${_money(newValue)}',
      PolicyEventType.unknown => event.eventType.label,
    };
  }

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
