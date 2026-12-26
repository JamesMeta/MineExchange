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
  final ValueChanged<double> onTaxRateChanged;

  const ColonyPolicySection({
    super.key,
    required this.colony,
    required this.onTaxRateChanged,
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

  /// Bumped after every saved change so the history reloads.
  int _historyRevision = 0;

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
            revision: _historyRevision,
          ),
        ],
      ),
    );
  }

  // ── Tax ────────────────────────────────────────────────────────────────────

  /// Saves the new tax rate, updates the header and logs the change.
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

  Future<void> _openNewTariffDialog() async {
    final yourTariffs = await _yourTariffsFuture ?? const <Tariff>[];
    if (!mounted) return;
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
    final yourTariffs = await _yourTariffsFuture ?? const <Tariff>[];
    if (!mounted) return;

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
            loadColonies: SupabaseHelper.company.getCompanies,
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

  /// Adds a change to the policy history and reloads it. The change has
  /// already been saved, so a failed log is only reported, not undone.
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
    if (!logged) {
      developer.log(
        'Policy change saved but not added to the history: '
        '${eventType.dbValue}',
      );
    }
    if (mounted) setState(() => _historyRevision++);
  }

  /// Tells [target] that this colony placed or raised a tariff on them.
  Future<void> _notifyTariffTarget(TariffTarget target, double rate) async {
    // TODO: Notifications - tell colony target.id's owner that
    // widget.colony.name placed a tariff of `rate` on them. Called when a
    // tariff is placed or raised, not when it is lowered or removed.
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Saves [rate] (a fraction, 0–1) as the colony's tax rate. Resolves to
  /// true on success.
  Future<bool> _updateTaxRate(double rate) async {
    // TODO: Connect backend - update `companies` set tax_rate = rate where
    // id = widget.colony.id (chain .select() to confirm the row changed).
    return false;
  }

  /// Tariffs this colony places on others, newest change first.
  Future<List<Tariff>?> _fetchYourTariffs() async {
    // TODO: Connect backend - select from `tariffs`
    //   '*, colony:target_company_id(id, name, avatar_url)'
    // where company_id = widget.colony.id, ordered by updated_at descending,
    // mapped with Tariff.fromMap. Return null on error.
    return const [];
  }

  /// Tariffs other colonies place on this one, highest rate first.
  Future<List<Tariff>?> _fetchTariffsOnColony() async {
    // TODO: Connect backend - select from `tariffs`
    //   '*, colony:company_id(id, name, avatar_url)'
    // where target_company_id = widget.colony.id, ordered by rate
    // descending, mapped with Tariff.fromMap. Return null on error.
    return const [];
  }

  /// Places or changes this colony's tariff on [targetColonyId]. Resolves to
  /// true on success.
  Future<bool> _upsertTariff(int targetColonyId, double rate) async {
    // TODO: Connect backend - upsert into `tariffs`
    //   {company_id: widget.colony.id, target_company_id: targetColonyId,
    //    rate: rate, updated_at: DateTime.now().toUtc().toIso8601String()}
    // with onConflict: 'company_id,target_company_id' (needs the unique
    // constraint on that pair), then .select().
    return false;
  }

  /// Deletes the tariff row [tariffId]. Resolves to true on success.
  Future<bool> _deleteTariff(int tariffId) async {
    // TODO: Connect backend - delete from `tariffs` where id = tariffId
    // (chain .select() to confirm a row was deleted).
    return false;
  }

  /// One page of the colony's policy events, newest first.
  Future<List<ColonyPolicyEvent>?> _fetchPolicyEvents({
    required int offset,
    required int limit,
    List<PolicyEventType>? types,
  }) async {
    // TODO: Connect backend - select from `colony_policy_events`
    //   '*, target_colony:target_company_id(name)'
    // where company_id = widget.colony.id, and when types is not null
    // .inFilter('event_type', [for (t in types) t.dbValue]),
    // ordered by created_at descending, .range(offset, offset + limit - 1),
    // mapped with ColonyPolicyEvent.fromMap. Return null on error.
    return const [];
  }

  void _refreshTariffs() {
    if (!mounted) return;
    setState(() {
      _yourTariffsFuture = _fetchYourTariffs();
      _tariffsOnYouFuture = _fetchTariffsOnColony();
    });
  }
}
