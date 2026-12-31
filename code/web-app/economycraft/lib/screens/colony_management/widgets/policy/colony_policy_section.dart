import 'dart:developer' as developer;

import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/common_widgets/confirmation_dialog_widget.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_history_card.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/tariff_editor_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/tariffs_on_you_card.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/tax_rate_card.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/your_tariffs_card.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Policy section: the colony's tax rate, the tariffs it places on other
/// colonies, the tariffs placed on it and its policy history.
///
/// Holds the backend calls; the cards own their UI state. Every change is
/// saved first and then logged with [SupabaseHelper.company.logPolicyEvent].
class ColonyPolicySection extends StatefulWidget {
  final Company colony;

  /// Goes up when a citizen is added or bailed out, in any section. Bailouts
  /// are in the policy history, so it reloads.
  final int citizenRevision;

  /// Goes up when a tax, tariff or campaign change is logged, in any section,
  /// which reloads the policy history.
  final int policyRevision;
  final ValueChanged<double> onTaxRateChanged;

  /// Called once a tax or tariff change is in the policy history. Expected to
  /// raise [policyRevision].
  final VoidCallback onPolicyLogged;

  const ColonyPolicySection({
    super.key,
    required this.colony,
    required this.citizenRevision,
    required this.policyRevision,
    required this.onTaxRateChanged,
    required this.onPolicyLogged,
  });

  @override
  State<ColonyPolicySection> createState() => _ColonyPolicySectionState();
}

class _ColonyPolicySectionState extends State<ColonyPolicySection>
    with SnackbarService {
  static const double _wideLayoutBreakpoint = 900;
  static final _percentFormat = NumberFormat.decimalPercentPattern(
    decimalDigits: 1,
  );

  late Future<List<Tariff>?> _yourTariffsFuture;
  late Future<List<Tariff>?> _tariffsOnYouFuture;

  @override
  void initState() {
    super.initState();
    _yourTariffsFuture = _fetchYourTariffs();
    _tariffsOnYouFuture = _fetchTariffsOnColony();
  }

  @override
  Widget build(BuildContext context) {
    final taxCard = TaxRateCard(
      currentRate: widget.colony.taxRate,
      gdp7d: widget.colony.evaluation,
      taxIncomeDaily: widget.colony.taxIncomeDaily,
      onSave: _saveTaxRate,
    );
    final tariffsOnYouCard = TariffsOnYouCard(
      tariffsFuture: _tariffsOnYouFuture,
      onRetaliate: _retaliate,
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < _wideLayoutBreakpoint) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    taxCard,
                    const SizedBox(height: 20),
                    tariffsOnYouCard,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: taxCard),
                  const SizedBox(width: 20),
                  Expanded(child: tariffsOnYouCard),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          YourTariffsCard(
            tariffsFuture: _yourTariffsFuture,
            onAdd: _openNewTariffDialog,
            onEdit: _openEditTariffDialog,
            onRemove: _confirmRemoveTariff,
          ),
          const SizedBox(height: 20),
          PolicyHistoryCard(
            loadEvents: _fetchPolicyEvents,
            // Both only go up, so a change to either changes the sum.
            revision: widget.policyRevision + widget.citizenRevision,
          ),
        ],
      ),
    );
  }

  // ── Tax ────────────────────────────────────────────────────────────────────

  /// Saves the new tax rate, updates the colony and logs the change.
  Future<bool> _saveTaxRate(double newRate) async {
    final oldRate = widget.colony.taxRate;
    final saved = await _updateTaxRate(newRate);
    if (!saved) return false;

    widget.onTaxRateChanged(newRate);
    await _logPolicyEvent(
      eventType: PolicyEventType.taxRate,
      oldValue: oldRate,
      newValue: newRate,
    );
    return true;
  }

  // ── Tariff dialogs ─────────────────────────────────────────────────────────

  /// This colony's tariffs, loaded again if they failed to load. If that fails
  /// too, says so and returns null: without them, a colony that already has a
  /// tariff would look like it has none, and its rate would be replaced.
  Future<List<Tariff>?> _requireYourTariffs() async {
    final loaded = await _yourTariffsFuture;
    if (loaded != null || !mounted) return loaded;

    final reload = _fetchYourTariffs();
    setState(() {
      _yourTariffsFuture = reload;
    });
    final reloaded = await reload;
    if (reloaded == null && mounted) {
      showErrorSnackbar(
        context,
        'Could not load your tariffs. Please try again.',
      );
    }
    return reloaded;
  }

  Future<void> _openNewTariffDialog() async {
    final yourTariffs = await _requireYourTariffs();
    if (!mounted || yourTariffs == null) return;
    await _openTariffDialog(
      excludedColonyIds: {
        widget.colony.id,
        for (final tariff in yourTariffs) tariff.targetCompanyId,
      },
    );
  }

  Future<void> _openEditTariffDialog(Tariff tariff) {
    return _openTariffDialog(
      fixedTarget: _targetOf(tariff),
      existingTariff: tariff,
    );
  }

  /// Opens the editor on the colony that tariffed this one: changing your
  /// tariff on them if you already have one, otherwise placing a new one.
  Future<void> _retaliate(Tariff tariffOnYou) async {
    final yourTariffs = await _requireYourTariffs();
    if (!mounted || yourTariffs == null) return;

    Tariff? existing;
    for (final tariff in yourTariffs) {
      if (tariff.targetCompanyId == tariffOnYou.companyId) existing = tariff;
    }
    await _openTariffDialog(
      fixedTarget: _targetOf(tariffOnYou),
      existingTariff: existing,
    );
  }

  Future<void> _openTariffDialog({
    TariffTarget? fixedTarget,
    Tariff? existingTariff,
    Set<int> excludedColonyIds = const {},
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder:
          (_) => TariffEditorDialog(
            fixedTarget: fixedTarget,
            existingTariff: existingTariff,
            loadColonies: _fetchTariffableColonies,
            excludedColonyIds: excludedColonyIds,
            onSave:
                (target, rate) => _setTariff(
                  target,
                  rate,
                  previousRate: existingTariff?.rate,
                ),
          ),
    );
    if (!mounted || saved != true) return;
    showSuccessSnackbar(context, 'Tariff saved.');
  }

  TariffTarget _targetOf(Tariff tariff) {
    return (
      id: tariff.otherColonyId,
      name: tariff.otherColonyName,
      avatarUrl: tariff.otherColonyAvatarUrl,
    );
  }

  // ── Tariff changes ─────────────────────────────────────────────────────────

  /// Places a tariff on [target], or changes it when [previousRate] is
  /// given. Logs the change and tells the target when it costs them more.
  Future<bool> _setTariff(
    TariffTarget target,
    double rate, {
    double? previousRate,
  }) async {
    final saved = await _upsertTariff(target.id, rate);
    if (!saved) return false;

    await _logPolicyEvent(
      eventType:
          previousRate == null
              ? PolicyEventType.tariffSet
              : PolicyEventType.tariffChanged,
      oldValue: previousRate,
      newValue: rate,
      targetColonyId: target.id,
    );
    if (previousRate == null || rate > previousRate) {
      await _notifyTariffTarget(target, rate);
    }
    _refreshTariffs();
    return true;
  }

  Future<void> _confirmRemoveTariff(Tariff tariff) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (_) => ConfirmationDialogWidget(
            title: 'Remove tariff?',
            content:
                'Your ${_percentFormat.format(tariff.rate)} tariff on '
                '${tariff.otherColonyName} will be lifted, and their goods '
                'will cost your citizens the normal price again.',
            confirmButtonText: 'Remove',
            cancelButtonText: 'Cancel',
            isDestructiveAction: true,
          ),
    );
    if (!mounted || confirmed != true) return;

    final removed = await _deleteTariff(tariff.id);
    if (!mounted) return;
    if (!removed) {
      showErrorSnackbar(context, 'The tariff could not be removed.');
      return;
    }

    await _logPolicyEvent(
      eventType: PolicyEventType.tariffRemoved,
      oldValue: tariff.rate,
      targetColonyId: tariff.targetCompanyId,
    );
    if (!mounted) return;
    showSuccessSnackbar(
      context,
      'Tariff on ${tariff.otherColonyName} removed.',
    );
    _refreshTariffs();
  }

  // ── Logging and notifications ──────────────────────────────────────────────

  /// Adds a change to the policy history and reports it, so the history
  /// reloads. The change has already been saved, so a failed log is only
  /// noted, not undone.
  Future<void> _logPolicyEvent({
    required PolicyEventType eventType,
    Object? oldValue,
    Object? newValue,
    int? targetColonyId,
  }) async {
    final logged = await SupabaseHelper.company.logPolicyEvent(
      colonyId: widget.colony.id,
      eventType: eventType,
      oldValue: oldValue,
      newValue: newValue,
      targetColonyId: targetColonyId,
    );
    if (logged) {
      widget.onPolicyLogged();
    } else {
      developer.log(
        'Policy change saved but not added to the history: '
        '${eventType.dbValue}',
      );
    }
  }

  /// Tells [target] that this colony placed or raised a tariff on them.
  Future<void> _notifyTariffTarget(TariffTarget target, double rate) async {
    // TODO: Notifications - tell colony target.id's owner that
    // widget.colony.name placed a tariff of `rate` on them. Called when a
    // tariff is placed or raised, not when it is lowered or removed.
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Every colony that can be tariffed, AI colonies included. The dialog
  /// leaves out this colony and those it already tariffs.
  Future<List<Company>?> _fetchTariffableColonies() {
    return SupabaseHelper.company.getAllColonies();
  }

  /// Saves [rate] (a fraction, 0–1) as the colony's tax rate. Resolves to
  /// true on success.
  Future<bool> _updateTaxRate(double rate) {
    return SupabaseHelper.company.updateColonyTaxRate(widget.colony.id, rate);
  }

  /// Tariffs this colony places on others, newest change first.
  Future<List<Tariff>?> _fetchYourTariffs() {
    return SupabaseHelper.company.fetchTariffsSetByColony(widget.colony.id);
  }

  /// Tariffs other colonies place on this one, highest rate first.
  Future<List<Tariff>?> _fetchTariffsOnColony() {
    return SupabaseHelper.company.fetchTariffsOnColony(widget.colony.id);
  }

  /// Places or changes this colony's tariff on [targetColonyId]. Resolves to
  /// true on success.
  Future<bool> _upsertTariff(int targetColonyId, double rate) {
    return SupabaseHelper.company.upsertTariff(
      colonyId: widget.colony.id,
      targetColonyId: targetColonyId,
      rate: rate,
    );
  }

  /// Deletes the tariff row [tariffId]. Resolves to true on success.
  Future<bool> _deleteTariff(int tariffId) {
    return SupabaseHelper.company.deleteTariff(tariffId);
  }

  /// One page of the colony's policy events, newest first.
  Future<List<ColonyPolicyEvent>?> _fetchPolicyEvents({
    required int offset,
    required int limit,
    List<PolicyEventType>? types,
  }) {
    return SupabaseHelper.company.fetchPolicyEvents(
      colonyId: widget.colony.id,
      offset: offset,
      limit: limit,
      types: types,
    );
  }

  void _refreshTariffs() {
    if (!mounted) return;
    setState(() {
      _yourTariffsFuture = _fetchYourTariffs();
      _tariffsOnYouFuture = _fetchTariffsOnColony();
    });
  }
}
