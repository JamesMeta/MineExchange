import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The tax rate, tariffs and campaigns that apply right now.
class InEffectCard extends StatelessWidget {
  final double taxRate;
  final Future<List<ColonyPolicyEvent>?> lastTaxChangeFuture;
  final Future<List<Tariff>?> tariffsSetFuture;
  final Future<List<Tariff>?> tariffsOnColonyFuture;
  final Future<List<AdCampaign>?> campaignsFuture;

  const InEffectCard({
    super.key,
    required this.taxRate,
    required this.lastTaxChangeFuture,
    required this.tariffsSetFuture,
    required this.tariffsOnColonyFuture,
    required this.campaignsFuture,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'In effect now',
      icon: Icons.gavel_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildRow<List<ColonyPolicyEvent>>(
            label: 'Sales tax',
            future: lastTaxChangeFuture,
            // The rate itself is already known without the history.
            failedText: formatRatePercent(taxRate),
            describe:
                (changes) => [
                  '${formatRatePercent(taxRate)}, '
                      '${changes.isEmpty ? 'never changed' : 'since ${formatShortDate(changes.first.createdAt.toLocal())}'}',
                ],
          ),
          const Divider(height: 24, color: AppColors.divider),
          _buildRow<List<Tariff>>(
            label: 'Tariffs you place',
            future: tariffsSetFuture,
            describe: (tariffs) => [_describeTariffs(tariffs)],
          ),
          const Divider(height: 24, color: AppColors.divider),
          _buildRow<List<Tariff>>(
            label: 'Tariffs on your colony',
            future: tariffsOnColonyFuture,
            describe: (tariffs) => [_describeTariffs(tariffs)],
          ),
          const Divider(height: 24, color: AppColors.divider),
          _buildRow<List<AdCampaign>>(
            label: 'Campaigns',
            future: campaignsFuture,
            describe:
                (campaigns) => [
                  if (campaigns.isEmpty) 'None',
                  for (final campaign in campaigns) _describeCampaign(campaign),
                ],
          ),
        ],
      ),
    );
  }

  /// A label with a line of text per entry [describe] returns.
  Widget _buildRow<T extends Object>({
    required String label,
    required Future<T?> future,
    required List<String> Function(T data) describe,
    String failedText = 'Could not load',
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: FutureContent<T>(
            future: future,
            skeleton: const SkeletonShimmer(
              child: Align(
                alignment: Alignment.centerRight,
                child: SkeletonBox(width: 120, height: 20),
              ),
            ),
            error: _buildValue(failedText),
            builder: (context, data) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  for (final line in describe(data)) _buildValue(line),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildValue(String text) {
    return Text(
      text,
      textAlign: TextAlign.right,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
    );
  }

  String _describeTariffs(List<Tariff> tariffs) {
    if (tariffs.isEmpty) return 'None';
    final highest = tariffs.reduce((a, b) => b.rate > a.rate ? b : a);
    final rate = formatRatePercent(highest.rate);
    return tariffs.length == 1
        ? '$rate, ${highest.otherColonyName}'
        : '${tariffs.length}, highest $rate (${highest.otherColonyName})';
  }

  String _describeCampaign(AdCampaign campaign) {
    final name = campaign.tier?.label ?? 'Campaign';
    if (campaign.isScheduled) {
      return '$name, starts ${formatShortDate(campaign.startedAt)}';
    }
    final days = campaign.daysRemaining;
    return '$name, $days ${days == 1 ? 'day' : 'days'} left';
  }
}
