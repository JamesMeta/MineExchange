import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Read-only account details: email, member colony, creation date and id.
class ProfileDetailsCard extends StatelessWidget {
  final String email;

  /// Colony the player is a member of, or null if they are not in one.
  final Company? linkedColony;
  final DateTime? createdAt;
  final int? userRowId;

  const ProfileDetailsCard({
    super.key,
    required this.email,
    required this.linkedColony,
    required this.createdAt,
    required this.userRowId,
  });

  static final _dateFormat = DateFormat('MMM dd, yyyy');

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Account Details',
      scale: 1.25,
      icon: Icons.badge_outlined,
      child: Column(
        children: [
          _buildDetailRow(
            icon: Icons.email_outlined,
            label: 'Email',
            value: Text(email.isEmpty ? 'N/A' : email, style: _valueStyle),
          ),
          _buildDivider(),
          _buildDetailRow(
            icon: Icons.holiday_village_outlined,
            label: 'Colony',
            value: _buildColonyValue(),
          ),
          _buildDivider(),
          _buildDetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Account created',
            value: Text(
              createdAt == null ? 'N/A' : _dateFormat.format(createdAt!),
              style: _valueStyle,
            ),
          ),
          _buildDivider(),
          _buildDetailRow(
            icon: Icons.tag,
            label: 'User ID',
            value: Text(userRowId?.toString() ?? 'N/A', style: _valueStyle),
          ),
        ],
      ),
    );
  }

  static const TextStyle _valueStyle = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required Widget value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 17,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(flex: 3, child: value),
        ],
      ),
    );
  }

  Widget _buildColonyValue() {
    final colony = linkedColony;
    if (colony == null) {
      return const Text(
        'Not a member of a colony',
        style: TextStyle(
          fontSize: 19,
          fontStyle: FontStyle.italic,
          color: AppColors.textMuted,
        ),
      );
    }

    return Row(
      children: [
        _buildColonyAvatar(colony.avatarUrl),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            colony.name,
            overflow: TextOverflow.ellipsis,
            style: _valueStyle,
          ),
        ),
      ],
    );
  }

  Widget _buildColonyAvatar(String avatarUrl) {
    const size = 30.0;
    const fallback = Icon(
      Icons.holiday_village,
      size: size,
      color: AppColors.diamondBlueDark,
    );
    if (avatarUrl.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        avatarUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, color: AppColors.divider);
  }
}
