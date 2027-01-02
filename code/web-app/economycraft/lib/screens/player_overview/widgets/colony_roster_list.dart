import 'package:economycraft/classes/colony_roster.dart';
import 'package:economycraft/classes/colony_roster_sort.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/player_overview/widgets/colony_roster_card.dart';
import 'package:economycraft/screens/player_overview/widgets/combined_gdp_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The combined GDP chart, then a searchable, sortable list of colonies and
/// their players. Server-wide totals stay in view underneath.
class ColonyRosterList extends StatefulWidget {
  final List<ColonyRoster> rosters;

  /// Every colony's GDP added together, one point per day.
  final Future<List<PriceVsTime>?> combinedGdpFuture;

  /// Loads what a colony's players owe, by player id, or what players without
  /// a colony owe if it is null. Resolves to null if unavailable.
  final Future<Map<int, double>?> Function(Company? colony) loadDebts;
  final Future<List<PriceVsTime>> Function(int playerId) loadNetworthHistory;

  const ColonyRosterList({
    super.key,
    required this.rosters,
    required this.combinedGdpFuture,
    required this.loadDebts,
    required this.loadNetworthHistory,
  });

  @override
  State<ColonyRosterList> createState() => _ColonyRosterListState();
}

class _ColonyRosterListState extends State<ColonyRosterList> {
  String _searchQuery = '';
  ColonyRosterSort _sort = ColonyRosterSort.highestGdp;

  @override
  Widget build(BuildContext context) {
    final visibleRosters = _visibleRosters();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                CombinedGdpCard(historyFuture: widget.combinedGdpFuture),
                _buildControls(),
                if (visibleRosters.isEmpty)
                  DashboardEmptyState(
                    icon: Icons.search_off,
                    message:
                        _searchQuery.trim().isEmpty
                            ? 'There are no colonies yet.'
                            : 'No colonies or players match your search.',
                  )
                else
                  _buildCards(visibleRosters),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.divider),
        _buildTotals(),
      ],
    );
  }

  // ── Controls ───────────────────────────────────────────────────────────────

  Widget _buildControls() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: TextField(
            decoration: _inputDecoration(
              hintText: 'Search colonies or players',
              icon: Icons.search,
            ),
            onChanged: (query) => setState(() => _searchQuery = query),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: DropdownButtonFormField<ColonyRosterSort>(
            value: _sort,
            isExpanded: true,
            decoration: _inputDecoration(icon: Icons.sort),
            items: [
              for (final sort in ColonyRosterSort.values)
                DropdownMenuItem(
                  value: sort,
                  child: Text(sort.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (sort) {
              if (sort != null) setState(() => _sort = sort);
            },
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({String? hintText, required IconData icon}) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Icon(icon),
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.borderStrong),
      ),
    );
  }

  // ── Colonies ───────────────────────────────────────────────────────────────

  /// Not a lazy list, so open cards stay open when scrolled out of view.
  Widget _buildCards(List<ColonyRoster> rosters) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        for (final roster in rosters)
          ColonyRosterCard(
            key: ValueKey(roster.colony?.id),
            roster: roster,
            loadedRosters: widget.rosters,
            loadDebts: () => widget.loadDebts(roster.colony),
            loadNetworthHistory: widget.loadNetworthHistory,
          ),
      ],
    );
  }

  Widget _buildTotals() {
    final colonyCount =
        widget.rosters.where((roster) => roster.colony != null).length;
    final playerCount = widget.rosters.fold(
      0,
      (total, roster) => total + roster.playerCount,
    );
    final aiCitizenCount = widget.rosters.fold(
      0,
      (total, roster) => total + roster.aiCitizenCount,
    );
    final totalGdp = widget.rosters.fold(
      0.0,
      (total, roster) => total + roster.gdp,
    );
    const style = TextStyle(
      fontWeight: FontWeight.bold,
      color: AppColors.textPrimary,
    );

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 24,
        runSpacing: 4,
        children: [
          Text('Colonies: $colonyCount', style: style),
          Text('Players: $playerCount', style: style),
          Text('AI citizens: $aiCitizenCount', style: style),
          Text(
            'Combined GDP (7d): ${formatWholeCurrency(totalGdp)}',
            style: style.copyWith(color: AppColors.emeraldGreenDark),
          ),
        ],
      ),
    );
  }

  List<ColonyRoster> _visibleRosters() {
    final matches =
        widget.rosters
            .map((roster) => roster.search(_searchQuery))
            .whereType<ColonyRoster>()
            .toList();
    return _sort.apply(matches);
  }
}
