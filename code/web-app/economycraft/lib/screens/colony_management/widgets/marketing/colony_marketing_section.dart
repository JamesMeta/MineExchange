import 'dart:developer' as developer;

import 'package:economycraft/classes/ad_campaign_order.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/screens/colony_management/widgets/marketing/active_campaigns_card.dart';
import 'package:economycraft/screens/colony_management/widgets/marketing/campaign_planner_card.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';

/// Marketing section: book an advertisement campaign and see the ones
/// running or scheduled. Holds the backend calls; the cards own their UI
/// state.
class ColonyMarketingSection extends StatefulWidget {
  final Company colony;

  /// Called once a campaign is saved and in the policy history.
  final VoidCallback onCampaignLaunched;

  const ColonyMarketingSection({
    super.key,
    required this.colony,
    required this.onCampaignLaunched,
  });

  @override
  State<ColonyMarketingSection> createState() => _ColonyMarketingSectionState();
}

class _ColonyMarketingSectionState extends State<ColonyMarketingSection> {
  late Future<List<AdCampaign>?> _campaignsFuture;

  @override
  void initState() {
    super.initState();
    _campaignsFuture = _fetchActiveCampaigns();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CampaignPlannerCard(
            population: widget.colony.population,
            campaignsFuture: _campaignsFuture,
            loadCostMultiplier: _fetchCostMultiplier,
            onLaunch: _launchCampaign,
          ),
          const SizedBox(height: 20),
          ActiveCampaignsCard(
            campaignsFuture: _campaignsFuture,
            onRefresh: _refresh,
          ),
        ],
      ),
    );
  }

  // ── Launching ──────────────────────────────────────────────────────────────

  /// Charges the owner for [order], then saves the campaign. Refunds the
  /// charge if the campaign can't be saved.
  ///
  /// Uses client-side table calls for now; to move to an RPC later so the
  /// charge and the saved campaign can't be half-applied.
  Future<CampaignLaunchResult> _launchCampaign(AdCampaignOrder order) async {
    if (order.days <= 0) return CampaignLaunchResult.failed;

    // Re-read the campaigns in case one was booked since the list loaded.
    final bookedCampaigns = await _fetchActiveCampaigns();
    if (bookedCampaigns == null) return CampaignLaunchResult.failed;
    if (order.exceedsOverlapLimit(bookedCampaigns)) {
      return CampaignLaunchResult.tooManyOverlapping;
    }

    // Re-read the balance so a stale value isn't written back.
    final balance = await _fetchBalance();
    if (balance == null) return CampaignLaunchResult.failed;
    if (balance < order.totalCost) {
      return CampaignLaunchResult.insufficientFunds;
    }

    final charged = await SupabaseHelper.player.updatePlayerBalance(
      balance - order.totalCost,
    );
    if (charged != true) return CampaignLaunchResult.failed;

    final saved = await _insertCampaign(order);
    if (!saved) {
      await SupabaseHelper.player.updatePlayerBalance(balance);
      return CampaignLaunchResult.failed;
    }

    // The campaign is paid for and saved, so a failed log is only reported.
    final logged = await _logCampaignPolicyEvent(order);
    if (!logged) {
      developer.log('Campaign launched but not added to the policy history');
    }

    widget.onCampaignLaunched();
    // The owner may have left the screen while the campaign was saving.
    if (mounted) _refresh();
    return CampaignLaunchResult.launched;
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Today's economy-wide cost multiplier (inflation), or null if it could
  /// not be loaded.
  Future<double?> _fetchCostMultiplier() async {
    final metrics = await SupabaseHelper.loan.getEconomyMetrics();
    return metrics?.costMultiplier;
  }

  /// The signed-in owner's balance, or null if it could not be loaded.
  Future<double?> _fetchBalance() async {
    final userData = await SupabaseHelper.player.getUserData();
    return (userData['money'] as num?)?.toDouble();
  }

  /// The colony's campaigns that haven't ended yet, soonest-ending first.
  Future<List<AdCampaign>?> _fetchActiveCampaigns() async {
    return SupabaseHelper.company.fetchAdCampaignsForColonyId(widget.colony.id);
  }

  /// Saves [order] as an `ad_campaigns` row. Resolves to true on success.
  Future<bool> _insertCampaign(AdCampaignOrder order) async {
    return SupabaseHelper.company.insertAdCampaignForColonyId(
      colonyId: widget.colony.id,
      tier: order.tier,
      startTime: order.startDate,
      endTime: order.endDate,
      cost: order.totalCost,
      populationAtPurchase: order.population,
    );
  }

  /// Adds the campaign to the colony's policy history. Resolves to true on
  /// success.
  Future<bool> _logCampaignPolicyEvent(AdCampaignOrder order) async {
    return SupabaseHelper.company.logPolicyEvent(
      colonyId: widget.colony.id,
      eventType: order.tier.policyEventType,
      newValue: order.totalCost,
    );
  }

  void _refresh() {
    setState(() {
      _campaignsFuture = _fetchActiveCampaigns();
    });
  }
}
