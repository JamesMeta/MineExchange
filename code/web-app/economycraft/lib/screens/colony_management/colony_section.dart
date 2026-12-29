import 'package:flutter/material.dart';

/// The sections of the colony management screen, in side-nav order.
enum ColonySection {
  overview(label: 'Overview', icon: Icons.dashboard_outlined),
  citizens(label: 'Citizens', icon: Icons.groups_outlined),
  economy(label: 'Economy', icon: Icons.insights_outlined),
  policy(label: 'Policy', icon: Icons.gavel_outlined),
  marketing(label: 'Marketing', icon: Icons.campaign_outlined),
  buildings(label: 'Buildings', icon: Icons.home_work_outlined),
  settings(label: 'Settings', icon: Icons.settings_outlined);

  final String label;
  final IconData icon;

  const ColonySection({required this.label, required this.icon});
}
