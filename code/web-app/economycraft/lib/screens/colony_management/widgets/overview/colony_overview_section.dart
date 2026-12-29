import 'package:economycraft/classes/colony_alert.dart';
import 'package:economycraft/classes/colony_gdp_change.dart';
import 'package:economycraft/classes/colony_overview_loader.dart';
import 'package:economycraft/classes/colony_revenue_summary.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/common_widgets/sparkline.dart';
import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_header_card.dart';
import 'package:economycraft/screens/colony_management/widgets/overview/attention_card.dart';
import 'package:economycraft/screens/colony_management/widgets/overview/in_effect_card.dart';
import 'package:economycraft/screens/colony_management/widgets/overview/recent_activity_card.dart';
import 'package:economycraft/screens/colony_management/widgets/overview/trend_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Overview section: the colony's key figures, what needs attention, which way the colony is heading
/// and what is in effect right now.
///
/// Every request starts at once and each card waits only for its own data.
class ColonyOverviewSection extends StatefulWidget {
  final Company colony;

  /// Goes up each time the owner comes back to this section, which reloads
  /// it so it shows changes made in the others.
  final int visit;

  /// Loaded by the dashboard, which also passes it to the Economy section.
  final Future<ColonyGdpChange?> gdpChangeFuture;
  final ValueChanged<ColonySection> onOpenSection;
  final ColonyOverviewLoader loader;

  const ColonyOverviewSection({
    super.key,
    required this.colony,
    required this.visit,
    required this.gdpChangeFuture,
    required this.onOpenSection,
    required this.loader,
  });

  @override
  State<ColonyOverviewSection> createState() => _ColonyOverviewSectionState();
}

class _ColonyOverviewSectionState extends State<ColonyOverviewSection> {
  static const EconomyRange _range = EconomyRange.month;
  static const double _wideLayoutBreakpoint = 900;
  static const double _trendRowBreakpoint = 640;
  static const double _cardSpacing = 20;

  late Future<ColonyAlertReport> _alertsFuture;
  late Future<TrendData?> _gdpTrendFuture;
  late Future<TrendData?> _revenueTrendFuture;
  late Future<TrendData?> _reputationTrendFuture;
  late Future<List<ColonyPolicyEvent>?> _lastTaxChangeFuture;
  late Future<List<Tariff>?> _tariffsSetFuture;
  late Future<List<Tariff>?> _tariffsOnColonyFuture;
  late Future<List<AdCampaign>?> _campaignsFuture;
  late Future<ColonyActivity?> _activityFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ColonyOverviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visit != widget.visit) _load();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColonyHeaderCard(
            colony: widget.colony,
            gdpChangeFuture: widget.gdpChangeFuture,
          ),
          const SizedBox(height: _cardSpacing),
          AttentionCard(reportFuture: _alertsFuture, onOpen: _openDestination),
          const SizedBox(height: _cardSpacing),
          _buildResponsiveRow(_trendRowBreakpoint, _buildTrendCards()),
          const SizedBox(height: _cardSpacing),
          _buildResponsiveRow(_wideLayoutBreakpoint, [
            InEffectCard(
              taxRate: widget.colony.taxRate,
              lastTaxChangeFuture: _lastTaxChangeFuture,
              tariffsSetFuture: _tariffsSetFuture,
              tariffsOnColonyFuture: _tariffsOnColonyFuture,
              campaignsFuture: _campaignsFuture,
            ),
            RecentActivityCard(activityFuture: _activityFuture),
          ]),
        ],
      ),
    );
  }

  List<Widget> _buildTrendCards() {
    void openEconomy() => widget.onOpenSection(ColonySection.economy);

    return [
      TrendCard(
        title: 'GDP',
        color: AppColors.emeraldGreenDark,
        dataFuture: _gdpTrendFuture,
        onTap: openEconomy,
      ),
      TrendCard(
        title: 'Government revenue',
        color: AppColors.diamondBlueDark,
        dataFuture: _revenueTrendFuture,
        onTap: openEconomy,
      ),
      TrendCard(
        title: 'Reputation',
        color: AppColors.warningAmberDark,
        isStepped: true,
        dataFuture: _reputationTrendFuture,
        onTap: openEconomy,
      ),
    ];
  }

  /// Equal columns, or a stack when narrower than [breakpoint].
  Widget _buildResponsiveRow(double breakpoint, List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _cardSpacing,
            children: children,
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _cardSpacing,
          children: [for (final child in children) Expanded(child: child)],
        );
      },
    );
  }

  void _openDestination(AlertDestination destination) {
    switch (destination) {
      case AlertDestination.loans:
        context.go('/home/loans');
      case AlertDestination.citizens:
        widget.onOpenSection(ColonySection.citizens);
      case AlertDestination.economy:
        widget.onOpenSection(ColonySection.economy);
      case AlertDestination.policy:
        widget.onOpenSection(ColonySection.policy);
      case AlertDestination.marketing:
        widget.onOpenSection(ColonySection.marketing);
    }
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  void _load() {
    final loader = widget.loader;
    final colonyId = widget.colony.id;
    final sinceDay = _range.startDay;

    final historyFuture = loader.fetchHistory(colonyId, sinceDay: sinceDay);
    final tradeFuture = loader.fetchTrade(colonyId, sinceDay: sinceDay);
    final policyFuture = loader.fetchPolicyEvents(colonyId, sinceDay: sinceDay);
    final reputationFuture = loader.fetchReputation(
      colonyId,
      sinceDay: sinceDay,
    );

    _lastTaxChangeFuture = loader.fetchLastTaxChange(colonyId);
    _tariffsSetFuture = loader.fetchTariffsSet(colonyId);
    _tariffsOnColonyFuture = loader.fetchTariffsOnColony(colonyId);
    _campaignsFuture = loader.fetchCurrentCampaigns(colonyId);
    _alertsFuture = _checkForAlerts(historyFuture, reputationFuture);
    _gdpTrendFuture = _buildGdpTrend(historyFuture);
    _revenueTrendFuture = _buildRevenueTrend(historyFuture, tradeFuture);
    _reputationTrendFuture = _buildReputationTrend(reputationFuture);
    _activityFuture = _combineActivity(reputationFuture, policyFuture);
  }

  Future<ColonyAlertReport> _checkForAlerts(
    Future<List<ColonyHistoryEntry>?> historyFuture,
    Future<List<ReputationEvent>?> reputationFuture,
  ) async {
    final (ownerLoans, citizens, reputation, history, tariffs, campaigns) =
        await (
          widget.loader.fetchOwnerLoans(),
          widget.loader.fetchCitizens(widget.colony.id),
          reputationFuture,
          historyFuture,
          _tariffsOnColonyFuture,
          _campaignsFuture,
        ).wait;
    return ColonyAlertReport.from(
      ownerId: widget.colony.userId,
      ownerLoans: ownerLoans,
      citizens: citizens,
      reputation: reputation,
      history: history,
      tariffsOnColony: tariffs,
      campaigns: campaigns,
    );
  }

  Future<TrendData?> _buildGdpTrend(
    Future<List<ColonyHistoryEntry>?> historyFuture,
  ) async {
    final history = await historyFuture;
    if (history == null) return null;
    if (history.isEmpty) {
      return (value: '', caption: '', points: const <SparklinePoint>[]);
    }

    final first = history.first.gdp;
    final last = history.last.gdp;
    return (
      value: formatSignedCurrency(last - first),
      caption:
          'From ${formatWholeCurrency(first)} to ${formatWholeCurrency(last)}, '
          '${_range.description}',
      points: [
        for (final entry in history) (time: entry.recordedAt, value: entry.gdp),
      ],
    );
  }

  Future<TrendData?> _buildRevenueTrend(
    Future<List<ColonyHistoryEntry>?> historyFuture,
    Future<List<ColonyTradeEntry>?> tradeFuture,
  ) async {
    final (history, trade) = await (historyFuture, tradeFuture).wait;
    if (history == null || trade == null) return null;

    final revenue = ColonyRevenueSummary.from(
      range: _range,
      history: history,
      trade: trade,
    );
    return (
      value: formatWholeCurrency(revenue.total),
      caption: 'Tax and tariffs, ${_range.description}',
      points: [
        for (var i = 0; i < revenue.buckets.length; i++)
          (
            time: revenue.buckets.endOf(i),
            value: revenue.salesTax[i] + revenue.tariffs[i],
          ),
      ],
    );
  }

  Future<TrendData?> _buildReputationTrend(
    Future<List<ReputationEvent>?> reputationFuture,
  ) async {
    final newestFirst = await reputationFuture;
    if (newestFirst == null) return null;

    // Without any changes, reputation has been at its current value all along.
    final current = widget.colony.reputation;
    final last =
        newestFirst.isEmpty ? current : newestFirst.first.reputationAfter;
    final first =
        newestFirst.isEmpty
            ? current
            : newestFirst.last.reputationAfter - newestFirst.last.delta;
    final change = last - first;
    return (
      value: change > 0 ? '+$change' : '$change',
      caption: 'From $first to $last, ${_range.description}',
      points: [
        (time: _range.startDay!, value: first.toDouble()),
        for (final event in newestFirst.reversed)
          (
            time: event.createdAt.toLocal(),
            value: event.reputationAfter.toDouble(),
          ),
        (time: DateTime.now(), value: last.toDouble()),
      ],
    );
  }

  Future<ColonyActivity?> _combineActivity(
    Future<List<ReputationEvent>?> reputationFuture,
    Future<List<ColonyPolicyEvent>?> policyFuture,
  ) async {
    final (reputation, policy) = await (reputationFuture, policyFuture).wait;
    if (reputation == null || policy == null) return null;
    return (reputation: reputation, policy: policy);
  }
}
