import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One tariff in a list: the other colony, the rate, when it last changed
/// and any actions.
class TariffRow extends StatelessWidget {
  static final _percentFormat = NumberFormat.decimalPercentPattern(
    decimalDigits: 1,
  );

  final Tariff tariff;
  final List<Widget> actions;

  const TariffRow({super.key, required this.tariff, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          MarketProductAvatar(
            showLoadingSpinner: false,
            imageUrl: tariff.otherColonyAvatarUrl,
            backgroundColor: AppColors.surfaceLight,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tariff.otherColonyName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Changed '
                  '${formatListingTimestamp(tariff.updatedAt.toIso8601String())}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.warningAmberLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _percentFormat.format(tariff.rate),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.warningAmberDark,
              ),
            ),
          ),
          if (actions.isNotEmpty) ...[const SizedBox(width: 8), ...actions],
        ],
      ),
    );
  }
}
