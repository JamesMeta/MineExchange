import 'package:economycraft/classes/modals/ai_type.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_detail_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_detail_panel.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_filter_bar.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_totals_row.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizens_table.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Citizens section: colony-wide totals, filters, a sortable table of
/// citizens and a detail panel for the selected one.
///
/// On wide screens the panel sits beside the table; on narrow screens
/// selecting a citizen opens it in a dialog instead.
class ColonyCitizensSection extends StatefulWidget {
  final Company colony;

  const ColonyCitizensSection({super.key, required this.colony});

  @override
  State<ColonyCitizensSection> createState() => _ColonyCitizensSectionState();
}

class _ColonyCitizensSectionState extends State<ColonyCitizensSection> {
  static const double _wideLayoutBreakpoint = 1000;
  static const double _detailPanelWidth = 380;

  late Future<_CitizensData?> _citizensFuture;

  CitizenFilter _filter = CitizenFilter.all;
  String _searchQuery = '';
  int? _selectedPlayerId;

  @override
  void initState() {
    super.initState();
    _citizensFuture = _fetchCitizens();
  }

  /// Adding a citizen in Settings changes the population, so reload then.
  @override
  void didUpdateWidget(covariant ColonyCitizensSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.colony.population != widget.colony.population) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_CitizensData?>(
      future: _citizensFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data;
        if (snapshot.hasError || data == null) {
          return _buildLoadError();
        }
        return _buildContent(data);
      },
    );
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  Widget _buildContent(_CitizensData data) {
    final visibleCitizens = _applyFilters(data.citizens);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;
        final selectedCitizen = _findSelected(data.citizens);

        final table = CitizensTable(
          citizens: visibleCitizens,
          ownerPlayerId: widget.colony.userId,
          jobNames: data.jobNames,
          selectedPlayerId: isWide ? _selectedPlayerId : null,
          onCitizenSelected:
              (citizen) =>
                  isWide
                      ? _selectCitizen(citizen)
                      : _openCitizenDialog(citizen, data.jobNames),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CitizenTotalsRow(citizens: data.citizens),
            const SizedBox(height: 16),
            CitizenFilterBar(
              selectedFilter: _filter,
              onFilterChanged: (filter) => setState(() => _filter = filter),
              onSearchChanged: (query) => setState(() => _searchQuery = query),
              onRefresh: _refresh,
            ),
            const SizedBox(height: 16),
            Expanded(
              child:
                  isWide
                      ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: table),
                          const SizedBox(width: 20),
                          SizedBox(
                            width: _detailPanelWidth,
                            child: CitizenDetailPanel(
                              citizen: selectedCitizen,
                              isOwner:
                                  selectedCitizen?.player.id ==
                                  widget.colony.userId,
                              jobName: _jobNameFor(
                                selectedCitizen,
                                data.jobNames,
                              ),
                              loadReputationEvents: _fetchReputationEvents,
                            ),
                          ),
                        ],
                      )
                      : table,
            ),
          ],
        );
      },
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            size: 50,
            color: AppColors.errorRedDark,
          ),
          const SizedBox(height: 15),
          const Text(
            'Could not load your citizens.',
            style: TextStyle(fontSize: 20, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 15),
          FilledButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh, size: 22),
            label: const Text('Try again'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.diamondBlueDark,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ── Selection ──────────────────────────────────────────────────────────────

  void _selectCitizen(ColonyCitizen citizen) {
    setState(() => _selectedPlayerId = citizen.player.id);
  }

  Future<void> _openCitizenDialog(
    ColonyCitizen citizen,
    Map<int, String> jobNames,
  ) async {
    await showDialog<void>(
      context: context,
      builder:
          (_) => CitizenDetailDialog(
            citizen: citizen,
            isOwner: citizen.player.id == widget.colony.userId,
            jobName: _jobNameFor(citizen, jobNames),
            loadReputationEvents: _fetchReputationEvents,
          ),
    );
  }

  ColonyCitizen? _findSelected(List<ColonyCitizen> citizens) {
    for (final citizen in citizens) {
      if (citizen.player.id == _selectedPlayerId) return citizen;
    }
    return null;
  }

  String? _jobNameFor(ColonyCitizen? citizen, Map<int, String> jobNames) {
    final aiTypeId = citizen?.player.aiTypeId;
    return aiTypeId == null ? null : jobNames[aiTypeId];
  }

  // ── Filtering ──────────────────────────────────────────────────────────────

  List<ColonyCitizen> _applyFilters(List<ColonyCitizen> citizens) {
    final query = _searchQuery.trim().toLowerCase();
    return citizens.where((citizen) {
      final matchesSearch =
          query.isEmpty || citizen.player.name.toLowerCase().contains(query);
      return matchesSearch && _filter.matches(citizen);
    }).toList();
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Loads the citizens and the job names used to label AI citizens.
  Future<_CitizensData?> _fetchCitizens() async {
    final (citizens, jobs) =
        await (
          SupabaseHelper.company.getColonyCitizens(widget.colony.id),
          SupabaseHelper.company.getAiTypes(),
        ).wait;
    if (citizens == null) return null;

    return _CitizensData(
      citizens: citizens,
      jobNames: {for (final AiType job in jobs) job.id: job.name},
    );
  }

  Future<List<ReputationEvent>?> _fetchReputationEvents(int userId) {
    return SupabaseHelper.company.getCitizenReputationEvents(
      widget.colony.id,
      userId,
    );
  }

  void _refresh() {
    setState(() {
      _citizensFuture = _fetchCitizens();
    });
  }
}

/// Everything the section needs from one load.
class _CitizensData {
  final List<ColonyCitizen> citizens;

  /// `ai_type` row id → job name.
  final Map<int, String> jobNames;

  const _CitizensData({required this.citizens, required this.jobNames});
}
