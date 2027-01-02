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

  Future<CampaignLaunchResult> _launchCampaign(AdCampaignOrder order) async {
    final result = await SupabaseHelper.company.launchAdCampaign(
      colonyId: widget.colony.id,
      order: order,
    );

    if (result == CampaignLaunchResult.launched) widget.onCampaignLaunched();
    // Reload after a failure too, as it can mean the list is out of date. The
    // owner may have left the screen while the campaign was saving.
    if (mounted) _refresh();
    return result;
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Today's economy-wide cost multiplier (inflation), or null if it could
  /// not be loaded.
  Future<double?> _fetchCostMultiplier() async {
    final metrics = await SupabaseHelper.loan.getEconomyMetrics();
    return metrics?.costMultiplier;
  }

  /// The colony's campaigns that haven't ended yet, soonest-ending first.
  Future<List<AdCampaign>?> _fetchActiveCampaigns() async {
    return SupabaseHelper.company.fetchAdCampaignsForColonyId(widget.colony.id);
  }

  void _refresh() {
    setState(() {
      _campaignsFuture = _fetchActiveCampaigns();
    });
  }
}
