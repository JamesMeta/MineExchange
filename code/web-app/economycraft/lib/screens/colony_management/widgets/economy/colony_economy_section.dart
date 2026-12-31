import 'package:economycraft/classes/colony_economy_loader.dart';
import 'package:economycraft/classes/colony_gdp_change.dart';
import 'package:economycraft/classes/colony_revenue_summary.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/colony_debt_card.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_range_bar.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_summary_row.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/gdp_chart_card.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/reputation_chart_card.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/revenue_chart_card.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_balance_chart_card.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_by_item_dialog.dart';
import 'package:flutter/material.dart';

/// Economy section: how the colony's GDP, revenue, trade, debt and reputation
/// have moved, all over one date range.
///
/// Every request starts at once and each card waits only for its own data, so
/// one that fails doesn't blank the others.
class ColonyEconomySection extends StatefulWidget {
  final Company colony;

  /// Goes up when a citizen is added or bailed out, in any section, which
  /// reloads this one.
  final int citizenRevision;

  /// Goes up when a tax, tariff or campaign change is logged, which reloads
  /// the charts so they mark it.
  final int policyRevision;

  /// Loaded by the dashboard, which also passes it to the Overview.
  final Future<ColonyGdpChange?> gdpChangeFuture;

  /// Opens another section of the colony screen.
  final ValueChanged<ColonySection> onOpenSection;

  /// Refreshes what the dashboard loads: the colony and its GDP change.
  final VoidCallback onRefresh;
  final ColonyEconomyLoader loader;

  const ColonyEconomySection({
    super.key,
    required this.colony,
    required this.citizenRevision,
    required this.policyRevision,
    required this.gdpChangeFuture,
    required this.onOpenSection,
    required this.onRefresh,
    this.loader = const ColonyEconomyLoader(),
  });

  @override
  State<ColonyEconomySection> createState() => _ColonyEconomySectionState();
}

class _ColonyEconomySectionState extends State<ColonyEconomySection> {
  static const double _wideLayoutBreakpoint = 900;
  static const double _cardSpacing = 20;

  EconomyRange _range = EconomyRange.month;

  late Future<List<ColonyHistoryEntry>?> _historyFuture;
  late Future<List<ColonyTradeEntry>?> _tradeFuture;
  late Future<List<ReputationEvent>?> _reputationFuture;
  late Future<List<Loan>?> _ownerLoansFuture;
  late Future<List<ColonyCitizen>?> _citizensFuture;

  // What each card draws, put together from the requests above.
  late Future<GdpChartData?> _gdpChartFuture;
  late Future<ColonyRevenueSummary?> _revenueFuture;
  late Future<RevenueChartData?> _revenueChartFuture;
  late Future<TradeChartData?> _tradeChartFuture;
  late Future<ReputationChartData?> _reputationChartFuture;

  @override
  void initState() {
    super.initState();
    _loadRange();
    _loadDebt();
  }

  @override
  void didUpdateWidget(covariant ColonyEconomySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final citizensChanged = oldWidget.citizenRevision != widget.citizenRevision;
    final policyChanged = oldWidget.policyRevision != widget.policyRevision;
    if (citizensChanged || policyChanged) _loadRange();
    if (citizensChanged) _loadDebt();
  }

  @override
  Widget build(BuildContext context) {
    final revenueCard = RevenueChartCard(
      dataFuture: _revenueChartFuture,
      currentTaxRate: widget.colony.taxRate,
    );
    final tradeCard = TradeBalanceChartCard(
      dataFuture: _tradeChartFuture,
      onViewByItem: _openTradeByItem,
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EconomyRangeBar(
            selectedRange: _range,
            onRangeChanged: _changeRange,
            onRefresh: _refresh,
          ),
          const SizedBox(height: _cardSpacing),
          EconomySummaryRow(
            colony: widget.colony,
            range: _range,
            gdpChangeFuture: widget.gdpChangeFuture,
            revenueFuture: _revenueFuture,
            reputationFuture: _reputationFuture,
            tradeFuture: _tradeFuture,
          ),
          const SizedBox(height: _cardSpacing),
          GdpChartCard(dataFuture: _gdpChartFuture),
          const SizedBox(height: _cardSpacing),
          _buildSideBySide(revenueCard, tradeCard),
          const SizedBox(height: _cardSpacing),
          ColonyDebtCard(
            colony: widget.colony,
            ownerLoansFuture: _ownerLoansFuture,
            citizensFuture: _citizensFuture,
            historyFuture: _historyFuture,
            onViewCitizens: () => widget.onOpenSection(ColonySection.citizens),
          ),
          const SizedBox(height: _cardSpacing),
          ReputationChartCard(dataFuture: _reputationChartFuture),
        ],
      ),
    );
  }

  /// Two cards in a row, or stacked when there isn't room.
  Widget _buildSideBySide(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _wideLayoutBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: _cardSpacing), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: _cardSpacing),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  void _changeRange(EconomyRange range) {
    if (range == _range) return;
    setState(() {
      _range = range;
      _loadRange();
    });
  }

  void _refresh() {
    widget.onRefresh();
    setState(() {
      _loadRange();
      _loadDebt();
    });
  }

  Future<void> _openTradeByItem() {
    return showDialog<void>(
      context: context,
      builder:
          (_) => TradeByItemDialog(
            initialRange: _range,
            loadTrade: _fetchTradeChart,
            onReviewTariffs: () => widget.onOpenSection(ColonySection.policy),
          ),
    );
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Starts every request that depends on the date range.
  void _loadRange() {
    final range = _range;
    final colonyId = widget.colony.id;
    final sinceDay = range.startDay;
    final loader = widget.loader;

    _historyFuture = loader.fetchHistory(colonyId, sinceDay: sinceDay);
    _tradeFuture = loader.fetchTrade(colonyId, sinceDay: sinceDay);
    _reputationFuture = loader.fetchReputation(colonyId, sinceDay: sinceDay);
    final campaignsFuture = loader.fetchCampaigns(colonyId, sinceDay: sinceDay);
    final policyFuture = loader.fetchPolicyEvents(colonyId, sinceDay: sinceDay);

    _gdpChartFuture = _combineGdp(
      range,
      _historyFuture,
      campaignsFuture,
      policyFuture,
    );
    _revenueFuture = _combineRevenue(range, _historyFuture, _tradeFuture);
    _revenueChartFuture = _combineRevenueChart(_revenueFuture, policyFuture);
    _tradeChartFuture = _tradeFuture.then(
      (entries) => entries == null ? null : (range: range, entries: entries),
    );
    _reputationChartFuture = _reputationFuture.then(
      (events) => events == null ? null : (range: range, events: events),
    );
  }

  /// Debt is what is owed right now, so it ignores the date range.
  void _loadDebt() {
    _ownerLoansFuture = widget.loader.fetchOwnerLoans();
    _citizensFuture = widget.loader.fetchCitizens(widget.colony.id);
  }

  Future<TradeChartData?> _fetchTradeChart(EconomyRange range) async {
    final entries = await widget.loader.fetchTrade(
      widget.colony.id,
      sinceDay: range.startDay,
    );
    return entries == null ? null : (range: range, entries: entries);
  }

  Future<GdpChartData?> _combineGdp(
    EconomyRange range,
    Future<List<ColonyHistoryEntry>?> historyFuture,
    Future<List<AdCampaign>?> campaignsFuture,
    Future<List<ColonyPolicyEvent>?> policyFuture,
  ) async {
    final (history, campaigns, policyEvents) =
        await (historyFuture, campaignsFuture, policyFuture).wait;
    if (history == null) return null;
    return (
      range: range,
      history: history,
      campaigns: campaigns,
      policyEvents: policyEvents,
    );
  }

  /// Needs both halves: showing tax without tariffs would look like the total.
  Future<ColonyRevenueSummary?> _combineRevenue(
    EconomyRange range,
    Future<List<ColonyHistoryEntry>?> historyFuture,
    Future<List<ColonyTradeEntry>?> tradeFuture,
  ) async {
    final (history, trade) = await (historyFuture, tradeFuture).wait;
    if (history == null || trade == null) return null;
    return ColonyRevenueSummary.from(
      range: range,
      history: history,
      trade: trade,
    );
  }

  Future<RevenueChartData?> _combineRevenueChart(
    Future<ColonyRevenueSummary?> revenueFuture,
    Future<List<ColonyPolicyEvent>?> policyFuture,
  ) async {
    final (revenue, policyEvents) = await (revenueFuture, policyFuture).wait;
    if (revenue == null) return null;
    return (revenue: revenue, policyEvents: policyEvents);
  }
}
