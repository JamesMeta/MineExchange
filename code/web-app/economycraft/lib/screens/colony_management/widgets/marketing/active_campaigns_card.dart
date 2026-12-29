import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The colony's campaigns that are running now or booked to start later.
class ActiveCampaignsCard extends StatelessWidget {
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat.MMMd();

  final Future<List<AdCampaign>?> campaignsFuture;
  final VoidCallback onRefresh;

  const ActiveCampaignsCard({
    super.key,
    required this.campaignsFuture,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Active campaigns',
      icon: Icons.bolt_outlined,
      colorTheme: AppColorThemes.diamond,
      actionLabel: 'Refresh',
      onActionPressed: onRefresh,
      child: FutureContent<List<AdCampaign>>(
        future: campaignsFuture,
        skeleton: const SkeletonShimmer(
          child: ListSkeleton(
            rowCount: 2,
            rowHeight: 66,
            avatarSize: 24,
            hasSubtitle: true,
          ),
        ),
        error: _buildMessage('Could not load your campaigns.'),
        builder: (context, campaigns) {
          if (campaigns.isEmpty) {
            return _buildMessage(
              'No campaigns running. Start one above to boost your '
              'colony\'s visibility.',
            );
          }
          return Column(
            children: [
              for (var i = 0; i < campaigns.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.divider),
                _buildCampaignRow(campaigns[i]),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildMessage(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        message,
        style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
      ),
    );
  }

  Widget _buildCampaignRow(AdCampaign campaign) {
    final boostPercent = campaign.tier?.visibilityBoostPercent ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(
            campaign.tier?.icon ?? Icons.campaign_outlined,
            color: AppColors.diamondBlueDark,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        campaign.tier?.label ?? 'Campaign',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusChip(campaign),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_dateFormat.format(campaign.startedAt)} – '
                  '${_dateFormat.format(campaign.endsAt)} · '
                  '+$boostPercent% visibility · '
                  '${_currencyFormat.format(campaign.cost)} paid',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _timingLabel(campaign),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(AdCampaign campaign) {
    final theme =
        campaign.isScheduled ? AppColorThemes.warning : AppColorThemes.emerald;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.light,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        campaign.isScheduled ? 'Scheduled' : 'Running',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: theme.dark,
        ),
      ),
    );
  }

  String _timingLabel(AdCampaign campaign) {
    if (campaign.isScheduled) {
      return 'Starts ${_dateFormat.format(campaign.startedAt)}';
    }
    final days = campaign.daysRemaining;
    return '$days ${days == 1 ? 'day' : 'days'} left';
  }
}
