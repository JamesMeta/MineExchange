import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/reloading_fade.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Medium block summarising the player's colony: avatar, name, population,
/// reputation and evaluation.
class ColonySummaryCard extends StatelessWidget {
  final Future<Company?> colonyFuture;
  final ValueChanged<Company> onViewColony;

  const ColonySummaryCard({
    super.key,
    required this.colonyFuture,
    required this.onViewColony,
  });

  static final _currencyFormat = NumberFormat.compactCurrency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _numberFormat = NumberFormat.decimalPattern();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Company?>(
      future: colonyFuture,
      builder: (context, snapshot) {
        final colony = snapshot.data;
        return DashboardCard(
          title: 'My Colony',
          icon: Icons.castle,
          colorTheme: AppColorThemes.warning,
          actionLabel: colony == null ? null : 'Manage',
          onActionPressed: colony == null ? null : () => onViewColony(colony),
          child: ReloadingFade(
            isReloading:
                colony != null &&
                snapshot.connectionState == ConnectionState.waiting,
            child: _buildBody(snapshot),
          ),
        );
      },
    );
  }

  Widget _buildBody(AsyncSnapshot<Company?> snapshot) {
    // While reloading, the old colony stays up until the new one arrives.
    if (snapshot.connectionState == ConnectionState.waiting &&
        !snapshot.hasData) {
      return const DashboardLoadingPlaceholder(height: 200);
    }
    if (snapshot.hasError) {
      return const DashboardEmptyState.error(
        message: 'Could not load your colony.',
      );
    }

    final colony = snapshot.data;
    if (colony == null) {
      return const DashboardEmptyState(
        icon: Icons.castle_outlined,
        message: 'You do not own a colony yet.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildIdentityRow(colony),
        const SizedBox(height: 16),
        _ColonyStatRow(
          icon: Icons.groups,
          label: 'Population',
          value: _numberFormat.format(colony.population),
        ),
        _ColonyStatRow(
          icon: Icons.star,
          label: 'Reputation',
          value: _numberFormat.format(colony.reputation),
        ),
        _ColonyStatRow(
          icon: Icons.paid,
          label: 'Evaluation',
          value: _currencyFormat.format(colony.evaluation),
        ),
      ],
    );
  }

  Widget _buildIdentityRow(Company colony) {
    const size = 64.0;
    final fallback = Container(
      width: size,
      height: size,
      color: AppColors.warningAmberLight,
      child: const Icon(
        Icons.castle,
        size: 32,
        color: AppColors.warningAmberDark,
      ),
    );

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child:
              colony.avatarUrl.isEmpty
                  ? fallback
                  : Image.network(
                    colony.avatarUrl,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => fallback,
                  ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  colony.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (colony.verified) ...[
                const SizedBox(width: 6),
                const Tooltip(
                  message: 'Verified colony',
                  child: Icon(
                    Icons.verified,
                    size: 18,
                    color: AppColors.diamondBlueDark,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ColonyStatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ColonyStatRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.warningAmberDark),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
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
