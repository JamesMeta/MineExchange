import 'package:economycraft/classes/colony_roster.dart';
import 'package:economycraft/classes/combined_gdp.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/base_screen_widget.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/screen_central_body.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/player_overview/widgets/colony_roster_list.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';

/// The combined GDP of all colonies over time, then every colony with its
/// owner, GDP and players.
class PlayerOverviewScreen extends StatefulWidget {
  const PlayerOverviewScreen({super.key});

  @override
  State<PlayerOverviewScreen> createState() => _PlayerOverviewScreenState();
}

class _PlayerOverviewScreenState extends State<PlayerOverviewScreen> {
  static const double _wideLayoutBreakpoint = 1000;

  late Future<List<ColonyRoster>?> _rostersFuture;
  late Future<List<PriceVsTime>?> _combinedGdpFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _rostersFuture = _fetchRosters();
    _combinedGdpFuture = _fetchCombinedGdp(_rostersFuture);
  }

  void _refresh() => setState(_loadData);

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isWide = screenSize.width >= _wideLayoutBreakpoint;

    return BaseScreenWidget(
      appBarTitle: const Text(
        'Player Overview',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      appBarActions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
          onPressed: _refresh,
        ),
        const SizedBox(width: 12),
      ],
      child: ScreenCentralBody(
        screenWidth: screenSize.width * (isWide ? 0.7 : 0.95),
        screenHeight: screenSize.height * 0.8,
        child: FutureContent<List<ColonyRoster>>(
          future: _rostersFuture,
          fillsHeight: true,
          skeleton: _buildSkeleton(),
          error: const Center(
            child: DashboardEmptyState.error(
              message: 'Could not load the colonies and their players.',
            ),
          ),
          builder:
              (context, rosters) => ColonyRosterList(
                rosters: rosters,
                combinedGdpFuture: _combinedGdpFuture,
                loadDebts: _fetchDebts,
                loadNetworthHistory: _fetchNetworthHistory,
              ),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(24),
      child: SkeletonShimmer(
        child: ListSkeleton(
          rowCount: 7,
          rowHeight: 96,
          avatarSize: 52,
          hasSubtitle: true,
        ),
      ),
    );
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Null if the colonies or players could not be loaded. No players counts
  /// as a failure, because the signed-in player is always one of them.
  Future<List<ColonyRoster>?> _fetchRosters() async {
    final (colonies, players) =
        await (
          SupabaseHelper.company.getAllColonies(),
          SupabaseHelper.player.getAllPlayers(),
        ).wait;
    if (colonies == null || players.isEmpty) return null;
    return ColonyRoster.group(colonies: colonies, players: players);
  }

  /// Every colony's GDP added together per day. Null if any colony's history
  /// could not be loaded, because the total would be too low without it.
  Future<List<PriceVsTime>?> _fetchCombinedGdp(
    Future<List<ColonyRoster>?> rostersFuture,
  ) async {
    final rosters = await rostersFuture;
    if (rosters == null) return null;

    final histories = await Future.wait([
      for (final roster in rosters)
        if (roster.colony case final colony?)
          SupabaseHelper.company.getColonyHistory(colony.id),
    ]);
    final loadedHistories =
        histories.whereType<List<ColonyHistoryEntry>>().toList();
    if (loadedHistories.length < histories.length) return null;
    return combineGdpByDay(loadedHistories);
  }

  /// What each player linked to [colony] owes on loans, by player id. With no
  /// colony, what the players without one owe. Null if it could not be loaded.
  Future<Map<int, double>?> _fetchDebts(Company? colony) async {
    if (colony == null) return _fetchDebtsWithoutColony();

    final citizens = await SupabaseHelper.company.getColonyCitizens(colony.id);
    if (citizens == null) return null;
    return {
      for (final citizen in citizens) citizen.player.id: citizen.totalDebt,
    };
  }

  /// Uses the loaded rosters rather than the cards on show, because a search
  /// may be hiding some of the players.
  Future<Map<int, double>?> _fetchDebtsWithoutColony() async {
    final rosters = await _rostersFuture;
    if (rosters == null) return null;

    return SupabaseHelper.loan.getPlayerDebts([
      for (final roster in rosters)
        if (roster.colony == null)
          for (final player in roster.players) player.id,
    ]);
  }

  Future<List<PriceVsTime>> _fetchNetworthHistory(int playerId) {
    return SupabaseHelper.player.getNetworthvsTimeForUserRowId(playerId);
  }
}
