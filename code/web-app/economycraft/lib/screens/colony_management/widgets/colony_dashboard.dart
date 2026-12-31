import 'package:economycraft/classes/colony_gdp_change.dart';
import 'package:economycraft/classes/colony_overview_loader.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/screens/colony_management/widgets/buildings/colony_buildings_section.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/colony_citizens_section.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_section_nav.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/colony_economy_section.dart';
import 'package:economycraft/screens/colony_management/widgets/marketing/colony_marketing_section.dart';
import 'package:economycraft/screens/colony_management/widgets/overview/colony_overview_section.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/colony_policy_section.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/colony_settings_section.dart';
import 'package:flutter/material.dart';

/// Section nav and the selected section's content.
///
/// A section is built the first time it is opened and then kept alive, so
/// each section loads its data once, and only if the owner visits it. The
/// Overview is the exception: it reloads on every visit, because it sums up
/// what the other sections change.
class ColonyDashboard extends StatefulWidget {
  static const double maxContentWidth = 1500;
  static const double wideLayoutBreakpoint = 900;
  static const double sideNavWidth = 220;

  /// Shown until the first refresh. The dashboard keeps its own copy after
  /// that.
  final Company initialColony;

  /// Whether [initialColony] may be out of date and should be refetched.
  final bool refreshOnOpen;
  final ColonyOverviewLoader loader;

  const ColonyDashboard({
    super.key,
    required this.initialColony,
    this.refreshOnOpen = false,
    this.loader = const ColonyOverviewLoader(),
  });

  @override
  State<ColonyDashboard> createState() => _ColonyDashboardState();
}

class _ColonyDashboardState extends State<ColonyDashboard> {
  ColonySection _selectedSection = ColonySection.overview;
  final Set<ColonySection> _openedSections = {ColonySection.overview};

  int _overviewVisit = 0;

  late Company _colony;

  /// Goes up with every edit, so a refetch that began before one is not
  /// used: it could put the old value back.
  int _colonyEdits = 0;

  /// Goes up when a citizen is added or bailed out, so that the opened
  /// sections showing citizens, their debt or bailouts reload.
  int _citizenRevision = 0;

  /// Goes up when a tax, tariff or campaign change is logged, so that the
  /// opened Economy charts and policy history show it.
  int _policyRevision = 0;

  late Future<ColonyGdpChange?> _gdpChangeFuture;

  @override
  void initState() {
    super.initState();
    _colony = widget.initialColony;
    _gdpChangeFuture = _fetchGdpChange();
    if (widget.refreshOnOpen) _refetchColony();
  }

  void _selectSection(ColonySection section) {
    if (section == _selectedSection) return;
    setState(() {
      if (section == ColonySection.overview) _overviewVisit++;
      _selectedSection = section;
      _openedSections.add(section);
    });
    if (section == ColonySection.overview) _refreshFigures();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ColonyDashboard.maxContentWidth,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide =
                  constraints.maxWidth >= ColonyDashboard.wideLayoutBreakpoint;
              return isWide ? _buildWideBody() : _buildNarrowBody();
            },
          ),
        ),
      ),
    );
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  /// Side nav on the left, section content filling the rest.
  Widget _buildWideBody() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: ColonyDashboard.sideNavWidth,
          child: ColonySectionNav(
            colony: _colony,
            selectedSection: _selectedSection,
            onSectionSelected: _selectSection,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(child: _buildSectionStack()),
      ],
    );
  }

  /// Horizontally scrolling nav above the section content.
  Widget _buildNarrowBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColonySectionNav(
          colony: _colony,
          selectedSection: _selectedSection,
          onSectionSelected: _selectSection,
          axis: Axis.horizontal,
        ),
        const SizedBox(height: 16),
        Expanded(child: _buildSectionStack()),
      ],
    );
  }

  /// Sections not yet opened are empty boxes, so they don't load anything.
  Widget _buildSectionStack() {
    return IndexedStack(
      index: _selectedSection.index,
      sizing: StackFit.expand,
      children: [
        for (final section in ColonySection.values)
          _openedSections.contains(section)
              ? _buildSection(section)
              : const SizedBox.shrink(),
      ],
    );
  }

  Widget _buildSection(ColonySection section) {
    return switch (section) {
      ColonySection.overview => ColonyOverviewSection(
        colony: _colony,
        visit: _overviewVisit,
        gdpChangeFuture: _gdpChangeFuture,
        onOpenSection: _selectSection,
        loader: widget.loader,
      ),
      ColonySection.citizens => ColonyCitizensSection(
        colony: _colony,
        citizenRevision: _citizenRevision,
        onCitizensChanged: _onCitizensChanged,
      ),
      ColonySection.economy => ColonyEconomySection(
        colony: _colony,
        citizenRevision: _citizenRevision,
        policyRevision: _policyRevision,
        gdpChangeFuture: _gdpChangeFuture,
        onOpenSection: _selectSection,
        onRefresh: _refreshFigures,
        loader: widget.loader,
      ),
      ColonySection.buildings => const ColonyBuildingsSection(),
      ColonySection.marketing => ColonyMarketingSection(
        colony: _colony,
        onCampaignLaunched: _onPolicyLogged,
      ),
      ColonySection.policy => ColonyPolicySection(
        colony: _colony,
        citizenRevision: _citizenRevision,
        policyRevision: _policyRevision,
        onTaxRateChanged:
            (rate) => _updateColony((colony) => colony.taxRate = rate),
        onPolicyLogged: _onPolicyLogged,
      ),
      ColonySection.settings => ColonySettingsSection(
        colony: _colony,
        onNameChanged: (name) => _updateColony((colony) => colony.name = name),
        onAvatarChanged:
            (url) => _updateColony((colony) => colony.avatarUrl = url),
        onPopulationChanged:
            (population) =>
                _updateColony((colony) => colony.population = population),
        onCitizenAdded: _onCitizensChanged,
      ),
    };
  }

  // ── Colony edits ───────────────────────────────────────────────────────────

  /// Applies an edit saved by a section and rebuilds, so every
  /// section shows the new value.
  void _updateColony(void Function(Company colony) applyEdit) {
    // The section may have finished saving after the owner left the screen.
    if (!mounted) return;
    setState(() {
      _colonyEdits++;
      applyEdit(_colony);
    });
  }

  void _onPolicyLogged() {
    if (!mounted) return;
    setState(() => _policyRevision++);
  }

  void _onCitizensChanged() {
    if (!mounted) return;
    setState(() => _citizenRevision++);
    _refreshFigures();
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Refreshes the figures shared by the sections: the colony's own, such as
  /// its reputation, and its GDP change.
  void _refreshFigures() {
    setState(() {
      _gdpChangeFuture = _fetchGdpChange();
    });
    _refetchColony();
  }

  /// Replaces the colony with its current version, or keeps the old one if
  /// that can't be loaded. Starts over if the owner made an edit meanwhile.
  Future<void> _refetchColony() async {
    final editsBefore = _colonyEdits;
    final colony = await widget.loader.fetchColony();
    if (!mounted || colony == null) return;

    if (editsBefore != _colonyEdits) return _refetchColony();
    setState(() => _colony = colony);
  }

  /// How GDP moved over the last week, or null if there isn't enough history.
  Future<ColonyGdpChange?> _fetchGdpChange() async {
    final today = economyToday();
    final history = await widget.loader.fetchHistory(
      _colony.id,
      sinceDay: DateTime(
        today.year,
        today.month,
        today.day - ColonyGdpChange.historyDays,
      ),
    );
    return history == null ? null : ColonyGdpChange.fromHistory(history);
  }
}
