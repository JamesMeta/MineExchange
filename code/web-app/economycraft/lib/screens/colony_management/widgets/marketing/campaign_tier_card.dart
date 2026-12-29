import 'package:economycraft/classes/ad_campaign_tier.dart';
import 'package:economycraft/common_widgets/loading_transition.dart';
import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A selectable card for one campaign tier: what it does, its visibility
/// boost and any reputation bonus, and what a day of it costs this colony.
class CampaignTierCard extends StatelessWidget {
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  final AdCampaignTier tier;

  /// What a day of this tier costs this colony today, population surcharge
  /// included, or null if it isn't known.
  final double? dailyCost;
  final bool isLoading;
  final bool isSelected;
  final VoidCallback onSelected;

  const CampaignTierCard({
    super.key,
    required this.tier,
    required this.dailyCost,
    required this.isLoading,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSelected ? AppColors.emeraldGreenDark : AppColors.border;

    return Material(
      color: isSelected ? AppColors.emeraldGreenMint : AppColors.surfaceWhite,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent, width: isSelected ? 2 : 1),
      ),
      child: InkWell(
        onTap: onSelected,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 10),
              Text(
                tier.description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildEffectChip(
                    '+${tier.visibilityBoostPercent}% visibility',
                    AppColorThemes.diamond,
                  ),
                  if (tier.reputationBonusPercent > 0)
                    _buildEffectChip(
                      '+${tier.reputationBonusPercent}% reputation',
                      AppColorThemes.emerald,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              LoadingTransition(
                stage: isLoading,
                child:
                    isLoading
                        ? const SkeletonShimmer(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SkeletonBox(width: 110, height: 29),
                          ),
                        )
                        : _buildPrice(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color:
                isSelected
                    ? AppColors.emeraldGreenLight
                    : AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            tier.icon,
            size: 20,
            color:
                isSelected
                    ? AppColors.emeraldGreenDark
                    : AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            tier.label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Icon(
          isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
          color: isSelected ? AppColors.emeraldGreenDark : AppColors.textMuted,
        ),
      ],
    );
  }

  /// A small coloured label for one of the campaign's effects.
  Widget _buildEffectChip(String label, AppColorTheme theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.light,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.primary.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: theme.dark,
        ),
      ),
    );
  }

  Widget _buildPrice() {
    final cost = dailyCost;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: cost == null ? '—' : _currencyFormat.format(cost),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const TextSpan(
            text: ' / day',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
