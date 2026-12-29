import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_content.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/tariff_row.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Tariffs other colonies have placed on this one. Read-only, with a shortcut
/// to place a tariff back on them.
class TariffsOnYouCard extends StatelessWidget {
  final Future<List<Tariff>?> tariffsFuture;
  final ValueChanged<Tariff> onRetaliate;

  const TariffsOnYouCard({
    super.key,
    required this.tariffsFuture,
    required this.onRetaliate,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Tariffs on your colony',
      icon: Icons.shield_outlined,
      colorTheme: AppColorThemes.error,
      actionLabel: 'How tariffs work',
      onActionPressed:
          () => PolicyHelpDialog.show(context, PolicyHelpTopic.tariffs),
      child: FutureContent<List<Tariff>>(
        future: tariffsFuture,
        skeleton: const SkeletonShimmer(
          child: ListSkeleton(
            rowCount: 2,
            rowHeight: 60,
            avatarSize: 40,
            hasSubtitle: true,
          ),
        ),
        error: _buildMessage('Could not load tariffs on your colony.'),
        builder: (context, tariffs) {
          if (tariffs.isEmpty) {
            return _buildMessage(
              'No colony has placed a tariff on you. Your citizens\' goods '
              'sell at full price everywhere.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'These colonies charge their citizens extra for your '
                  'citizens\' goods. A lower tax rate helps keep your prices '
                  'competitive in their markets.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              for (var i = 0; i < tariffs.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.divider),
                TariffRow(
                  tariff: tariffs[i],
                  actions: [
                    TextButton(
                      onPressed: () => onRetaliate(tariffs[i]),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.errorRedDark,
                      ),
                      child: const Text('Retaliate'),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildMessage(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        message,
        style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
      ),
    );
  }
}
