import 'dart:async';
import 'dart:developer' as developer;
import 'dart:math';

import 'package:economycraft/classes/menu_counters.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/ai_type.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/common_widgets/loading_transition.dart';
import 'package:economycraft/common_widgets/reloading_fade.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/bailout_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_detail_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_detail_panel.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_filter_bar.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_totals_row.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizens_table.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizens_table_skeleton.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Citizens section: colony-wide totals, filters, a sortable table of
/// citizens and a detail panel for the selected one.
///
/// On wide screens the panel sits beside the table; on narrow screens
/// selecting a citizen opens it in a dialog instead.
class ColonyCitizensSection extends StatefulWidget {
  final Company colony;

  /// Goes up when a citizen is added or bailed out, in any section, which
  /// reloads this one.
  final int citizenRevision;

  /// Called after a bailout. Expected to raise [citizenRevision].
  final VoidCallback onCitizensChanged;

  const ColonyCitizensSection({
    super.key,
    required this.colony,
    required this.citizenRevision,
    required this.onCitizensChanged,
  });

  @override
  State<ColonyCitizensSection> createState() => _ColonyCitizensSectionState();
}

class _ColonyCitizensSectionState extends State<ColonyCitizensSection>
    with SnackbarService {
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

  @override
  void didUpdateWidget(covariant ColonyCitizensSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.citizenRevision != widget.citizenRevision) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_CitizensData?>(
      future: _citizensFuture,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data;
        final hasFailed = data == null && !isLoading;
        return LoadingTransition(
          stage: hasFailed,
          fillsHeight: true,
          child:
              hasFailed
                  ? _buildLoadError()
                  : _buildContent(data, isLoading: isLoading),
        );
      },
    );
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  /// The totals, filters and panel are up from the start; only the figures
  /// and the table wait for [data], which is null during the first load.
  Widget _buildContent(_CitizensData? data, {required bool isLoading}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;
        final selectedCitizen = _findSelected(data?.citizens ?? const []);
        final jobNames = data?.jobNames ?? const <int, String>{};

        final table = LoadingTransition(
          stage: data == null,
          child:
              data == null
                  ? const CitizensTableSkeleton()
                  : _buildTable(data, isWide: isWide),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CitizenTotalsRow(citizens: data?.citizens),
            const SizedBox(height: 16),
            CitizenFilterBar(
              selectedFilter: _filter,
              onFilterChanged: (filter) => setState(() => _filter = filter),
              onSearchChanged: (query) => setState(() => _searchQuery = query),
              onRefresh: _refresh,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ReloadingFade(
                isReloading: isLoading && data != null,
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
                                jobName: _jobNameFor(selectedCitizen, jobNames),
                                loadReputationEvents: _fetchReputationEvents,
                                onBailOut: _openBailoutDialog,
                              ),
                            ),
                          ],
                        )
                        : table,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTable(_CitizensData data, {required bool isWide}) {
    return CitizensTable(
      citizens: _applyFilters(data.citizens),
      ownerPlayerId: widget.colony.userId,
      jobNames: data.jobNames,
      selectedPlayerId: isWide ? _selectedPlayerId : null,
      onCitizenSelected:
          (citizen) =>
              isWide
                  ? _selectCitizen(citizen)
                  : _openCitizenDialog(citizen, data.jobNames),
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
            onBailOut: _openBailoutDialog,
          ),
    );
  }

  // ── Bailouts ───────────────────────────────────────────────────────────────

  /// Opens the bailout dialog for one of a citizen's loans. On success,
  /// confirms it and reports it, so every section showing citizens reloads.
  Future<bool> _openBailoutDialog(ColonyCitizen citizen, Loan loan) async {
    final result = await showDialog<BailoutResult>(
      context: context,
      builder:
          (_) => BailoutDialog(
            citizenName: citizen.player.name,
            loan: loan,
            loadOwnerBalance: _fetchOwnerBalance,
            onBailOut: (amount) => _bailOutLoan(loan, amount),
            onAssumeLoan: () => _assumeLoan(loan),
          ),
    );
    if (!mounted || result == null) return false;

    final name = citizen.player.name;
    switch (result) {
      case BailoutResult.paid:
        showSuccessSnackbar(context, 'You bailed out $name.');
      case BailoutResult.assumed:
        _showLoanAssumedSnackbar(name);
    }
    widget.onCitizensChanged();
    return true;
  }

  /// A taken-over loan starts with a pledged payment of \$0, so point the
  /// owner to the Loans screen to set one before payments are missed.
  void _showLoanAssumedSnackbar(String citizenName) {
    // The message can outlast this screen, and its context with it.
    final router = GoRouter.of(context);
    showActionSnackbar(
      context,
      'You took over $citizenName\'s loan. Its pledged payment is \$0, so set '
      'one on the Loans screen to keep up with payments.',
      actionLabel: 'Manage loans',
      onAction: () => router.go('/home/loans'),
      duration: const Duration(seconds: 8),
      backgroundColor: AppColors.emeraldGreenDark,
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

  /// The signed-in owner's balance, or null if it could not be loaded.
  Future<double?> _fetchOwnerBalance() async {
    final userData = await SupabaseHelper.player.getUserData();
    return (userData['money'] as num?)?.toDouble();
  }

  /// Pays [amount] from the owner's balance towards [loan]. Resolves to
  /// true on success.
  Future<bool> _bailOutLoan(Loan loan, double amount) async {
    final response = await SupabaseHelper.loan.bailoutCitizenLoan(loan, amount);
    if (response != true) return false;
    // The owner can be a citizen too, so this may be their own loan.
    unawaited(menuCounters.refresh());

    await _logDebtReduced(
      principalBefore: loan.currentPrincipal,
      principalAfter: max(0, loan.currentPrincipal - amount),
    );
    return true;
  }

  /// Moves [loan] from its citizen to the colony owner without paying
  /// anything now. Resolves to true on success.
  Future<bool> _assumeLoan(Loan loan) async {
    final response = await SupabaseHelper.loan.changeLoanOwnershipToSelf(
      loan.id,
    );
    if (response != true) return false;
    // It is now the owner's loan, and may have missed payments.
    unawaited(menuCounters.refresh());

    // The citizen no longer owes anything on this loan.
    await _logDebtReduced(
      principalBefore: loan.currentPrincipal,
      principalAfter: 0,
    );
    return true;
  }

  /// Adds the bailout to the colony's policy history. The bailout has
  /// already gone through, so a failed log is only reported, not undone.
  Future<void> _logDebtReduced({
    required double principalBefore,
    required double principalAfter,
  }) async {
    final logged = await SupabaseHelper.company.logPolicyEvent(
      colonyId: widget.colony.id,
      eventType: PolicyEventType.citizenDebtReduced,
      oldValue: principalBefore,
      newValue: principalAfter,
    );
    if (!logged) {
      developer.log(
        'Bailout succeeded but was not added to the policy history',
      );
    }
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
