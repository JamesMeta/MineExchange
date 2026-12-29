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

  final Company colony;
  final ColonyOverviewLoader loader;

  const ColonyDashboard({
    super.key,
    required this.colony,
    this.loader = const ColonyOverviewLoader(),
  });

  @override
  State<ColonyDashboard> createState() => _ColonyDashboardState();
}

class _ColonyDashboardState extends State<ColonyDashboard> {
  ColonySection _selectedSection = ColonySection.overview;
  final Set<ColonySection> _openedSections = {ColonySection.overview};

  int _overviewVisit = 0;

  late final Future<ColonyGdpChange?> _gdpChangeFuture;

  @override
  void initState() {
    super.initState();
    _gdpChangeFuture = _fetchGdpChange();
  }

  void _selectSection(ColonySection section) {
    if (section == _selectedSection) return;
    setState(() {
      if (section == ColonySection.overview) _overviewVisit++;
      _selectedSection = section;
      _openedSections.add(section);
    });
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
            colony: widget.colony,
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
          colony: widget.colony,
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
        colony: widget.colony,
        visit: _overviewVisit,
        gdpChangeFuture: _gdpChangeFuture,
        onOpenSection: _selectSection,
        loader: widget.loader,
      ),
      ColonySection.citizens => ColonyCitizensSection(colony: widget.colony),
      ColonySection.economy => ColonyEconomySection(
        colony: widget.colony,
        gdpChangeFuture: _gdpChangeFuture,
        onOpenSection: _selectSection,
        loader: widget.loader,
      ),
      ColonySection.buildings => const ColonyBuildingsSection(),
      ColonySection.marketing => ColonyMarketingSection(colony: widget.colony),
      ColonySection.policy => ColonyPolicySection(
        colony: widget.colony,
        onTaxRateChanged:
            (rate) => _updateColony((colony) => colony.taxRate = rate),
      ),
      ColonySection.settings => ColonySettingsSection(
        colony: widget.colony,
        onNameChanged: (name) => _updateColony((colony) => colony.name = name),
        onAvatarChanged:
            (url) => _updateColony((colony) => colony.avatarUrl = url),
        onPopulationChanged:
            (population) =>
                _updateColony((colony) => colony.population = population),
      ),
    };
  }

  // ── Colony edits ───────────────────────────────────────────────────────────

  /// Applies an edit saved by a section and rebuilds, so every
  /// section shows the new value.
  void _updateColony(void Function(Company colony) applyEdit) {
    setState(() => applyEdit(widget.colony));
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// How GDP moved over the last week, or null if there isn't enough history.
  Future<ColonyGdpChange?> _fetchGdpChange() async {
    final today = economyToday();
    final history = await widget.loader.fetchHistory(
      widget.colony.id,
      sinceDay: DateTime(
        today.year,
        today.month,
        today.day - ColonyGdpChange.historyDays,
      ),
    );
    return history == null ? null : ColonyGdpChange.fromHistory(history);
  }
}
