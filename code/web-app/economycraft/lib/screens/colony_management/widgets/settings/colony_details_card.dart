import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Read-only facts about the colony that the owner can't change here.
class ColonyDetailsCard extends StatelessWidget {
  final Company colony;

  const ColonyDetailsCard({super.key, required this.colony});

  static final _dateFormat = DateFormat('MMM d, yyyy');

  @override
  Widget build(BuildContext context) {
    final visibilityFactor = colony.visibilityFactor;

    return DashboardCard(
      title: 'Details',
      icon: Icons.info_outline,
      child: Column(
        children: [
          _buildRow('Founded', _dateFormat.format(colony.createdAt)),
          _buildRow('Verified', colony.verified ? 'Yes' : 'No'),
          _buildRow('Visibility', colony.isPublic ? 'Public' : 'Private'),
          _buildRow(
            'Visibility factor',
            visibilityFactor == null ? '—' : visibilityFactor.toString(),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
