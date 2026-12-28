import 'package:economycraft/classes/colony_economy_loader.dart';
import 'package:economycraft/classes/colony_gdp_change.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/screens/colony_management/widgets/buildings/colony_buildings_section.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/colony_citizens_section.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_header_card.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_section_nav.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_section_placeholder.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/colony_economy_section.dart';
import 'package:economycraft/screens/colony_management/widgets/marketing/colony_marketing_section.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/colony_policy_section.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/colony_settings_section.dart';
import 'package:flutter/material.dart';

/// Header, section nav and the selected section's content.
///
/// A section is built the first time it is opened and then kept alive, so
/// each section loads its data once, and only if the owner visits it.
class ColonyDashboard extends StatefulWidget {
  final Company colony;
  final ColonyEconomyLoader economyLoader;

  const ColonyDashboard({
    super.key,
    required this.colony,
    this.economyLoader = const ColonyEconomyLoader(),
  });

  @override
  State<ColonyDashboard> createState() => _ColonyDashboardState();
}

class _ColonyDashboardState extends State<ColonyDashboard> {
  static const double _maxContentWidth = 1500;
  static const double _wideLayoutBreakpoint = 900;
  static const double _sideNavWidth = 220;

  ColonySection _selectedSection = ColonySection.overview;
  final Set<ColonySection> _openedSections = {ColonySection.overview};

  late final Future<ColonyGdpChange?> _gdpChangeFuture;

  @override
  void initState() {
    super.initState();
    _gdpChangeFuture = _fetchGdpChange();
  }

  void _selectSection(ColonySection section) {
    setState(() {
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
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ColonyHeaderCard(
                    colony: widget.colony,
                    gdpChangeFuture: _gdpChangeFuture,
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: isWide ? _buildWideBody() : _buildNarrowBody(),
                  ),
                ],
              );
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
          width: _sideNavWidth,
          child: ColonySectionNav(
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

  /// Each section replaces its placeholder here as it is built.
  Widget _buildSection(ColonySection section) {
    return switch (section) {
      ColonySection.citizens => ColonyCitizensSection(colony: widget.colony),
      ColonySection.economy => ColonyEconomySection(
        colony: widget.colony,
        gdpChangeFuture: _gdpChangeFuture,
        onOpenSection: _selectSection,
        loader: widget.economyLoader,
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
      _ => ColonySectionPlaceholder(section: section),
    };
  }

  // ── Colony edits ───────────────────────────────────────────────────────────

  /// Applies an edit saved by a section and rebuilds, so the header and
  /// every section show the new value.
  void _updateColony(void Function(Company colony) applyEdit) {
    setState(() => applyEdit(widget.colony));
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// How GDP moved over the last week, or null if there isn't enough history.
  Future<ColonyGdpChange?> _fetchGdpChange() async {
    final today = economyToday();
    final history = await widget.economyLoader.fetchHistory(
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
