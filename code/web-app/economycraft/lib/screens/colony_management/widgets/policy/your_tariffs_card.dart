import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_content.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_link.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/tariff_row.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The tariffs this colony places on other colonies, with buttons to add,
/// change and remove them.
class YourTariffsCard extends StatelessWidget {
  final Future<List<Tariff>?> tariffsFuture;
  final VoidCallback onAdd;
  final ValueChanged<Tariff> onEdit;
  final ValueChanged<Tariff> onRemove;

  const YourTariffsCard({
    super.key,
    required this.tariffsFuture,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Your tariffs',
      icon: Icons.block_outlined,
      colorTheme: AppColorThemes.warning,
      actionLabel: 'Add tariff',
      onActionPressed: onAdd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PolicyHelpLink(
            topic: PolicyHelpTopic.tariffs,
            label: 'How tariffs protect your industries',
          ),
          _buildTariffList(),
        ],
      ),
    );
  }

  Widget _buildTariffList() {
    return FutureContent<List<Tariff>>(
      future: tariffsFuture,
      skeleton: const SkeletonShimmer(
        child: ListSkeleton(
          rowCount: 2,
          rowHeight: 60,
          avatarSize: 40,
          hasSubtitle: true,
        ),
      ),
      error: _buildMessage('Could not load your tariffs.'),
      builder: (context, tariffs) {
        if (tariffs.isEmpty) {
          return _buildMessage(
            'You haven\'t placed any tariffs. Add one to make another '
            'colony\'s goods cost more for your citizens.',
          );
        }
        return Column(
          children: [
            for (var i = 0; i < tariffs.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: AppColors.divider),
              TariffRow(
                tariff: tariffs[i],
                actions: [
                  IconButton(
                    onPressed: () => onEdit(tariffs[i]),
                    tooltip: 'Change rate',
                    icon: const Icon(Icons.edit_outlined),
                    color: AppColors.textSecondary,
                  ),
                  IconButton(
                    onPressed: () => onRemove(tariffs[i]),
                    tooltip: 'Remove tariff',
                    icon: const Icon(Icons.delete_outline),
                    color: AppColors.errorRedDark,
                  ),
                ],
              ),
            ],
          ],
        );
      },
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
