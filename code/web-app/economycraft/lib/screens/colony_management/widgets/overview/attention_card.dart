import 'package:economycraft/classes/colony_alert.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/form_skeleton.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// What the owner should deal with, most serious first, each with a button
/// to where they can act on it.
class AttentionCard extends StatelessWidget {
  final Future<ColonyAlertReport> reportFuture;
  final ValueChanged<AlertDestination> onOpen;

  const AttentionCard({
    super.key,
    required this.reportFuture,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Needs attention',
      icon: Icons.notifications_none,
      colorTheme: AppColorThemes.warning,
      child: EconomyCardBody<ColonyAlertReport>(
        future: reportFuture,
        skeleton: const FormSkeleton(blockHeights: [44, 44]),
        builder: (context, report) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final alert in report.alerts) _buildAlert(alert),
              if (report.alerts.isEmpty && report.failedChecks.isEmpty)
                _buildNote(
                  Icons.check_circle_outline,
                  AppColors.emeraldGreenDark,
                  'Nothing needs your attention.',
                ),
              if (report.failedChecks.isNotEmpty)
                _buildNote(
                  Icons.error_outline,
                  AppColors.errorRedDark,
                  'Could not check ${report.failedChecks.join(', ')}.',
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAlert(ColonyAlert alert) {
    final (icon, theme) = switch (alert.severity) {
      AlertSeverity.critical => (Icons.error_outline, AppColorThemes.error),
      AlertSeverity.warning => (
        Icons.warning_amber_rounded,
        AppColorThemes.warning,
      ),
      AlertSeverity.notice => (Icons.info_outline, AppColorThemes.lapis),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.light,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.dark),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              alert.message,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: () => onOpen(alert.destination),
            style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
            child: Text(alert.destination.buttonLabel),
          ),
        ],
      ),
    );
  }

  Widget _buildNote(IconData icon, Color color, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
