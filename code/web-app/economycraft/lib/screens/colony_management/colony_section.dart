import 'package:flutter/material.dart';

/// The sections of the colony management screen, in side-nav order.
///
/// [plannedContent] describes what each section will hold and is shown on
/// its placeholder until the section is built.
enum ColonySection {
  overview(
    label: 'Overview',
    icon: Icons.dashboard_outlined,
    plannedContent: [
      'Needs attention: missed loan payments, reputation drops, campaigns ending soon',
      'Sparklines for GDP, tax revenue, reputation and evaluation',
      'Active tariffs and advertisement campaign at a glance',
    ],
  ),
  citizens(
    label: 'Citizens',
    icon: Icons.groups_outlined,
    plannedContent: [
      'Sortable table of citizens with balances and loan obligations',
      'Filters for citizens with loans or missed payments',
      'Side panel with a citizen\'s loans, products and reputation impact',
    ],
  ),
  economy(
    label: 'Economy',
    icon: Icons.insights_outlined,
    plannedContent: [
      'GDP (7-day rolling), tax revenue, evaluation and trade balance charts',
      'Reputation history chart with the events that caused each change',
      'Policy changes and campaigns marked on the charts',
    ],
  ),
  policy(
    label: 'Policy',
    icon: Icons.gavel_outlined,
    plannedContent: [
      'Tax rate editor with a revenue preview',
      'Tariffs on other colonies, and tariffs placed on yours',
      'History of policy changes',
    ],
  ),
  marketing(
    label: 'Marketing',
    icon: Icons.campaign_outlined,
    plannedContent: [
      'Cheap, medium and expensive campaign tiers priced by population',
      'Active campaign with time remaining and visibility boost',
      'GDP chart with past campaigns plotted on it',
    ],
  ),
  buildings(
    label: 'Buildings',
    icon: Icons.home_work_outlined,
    plannedContent: [
      'Catalogue of blockhuts available to buy for your colony',
      'Purchased blockhuts go to your inventory to withdraw in-game',
      'How many of each blockhut you already hold',
    ],
  ),
  settings(
    label: 'Settings',
    icon: Icons.settings_outlined,
    plannedContent: [
      'Colony name and avatar',
      'Population (honour system, subject to audits)',
      'Colony details such as founding date and verification',
    ],
  );

  final String label;
  final IconData icon;
  final List<String> plannedContent;

  const ColonySection({
    required this.label,
    required this.icon,
    required this.plannedContent,
  });
}
