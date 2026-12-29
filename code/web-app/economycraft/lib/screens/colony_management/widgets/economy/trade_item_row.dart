import 'package:economycraft/classes/colony_trade_summary.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_colors.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Column widths shared by the trade table's header and rows.
class TradeTableLayout {
  TradeTableLayout._();

  static const double amountWidth = 78;
  static const double balanceBarWidth = 90;
  static const EdgeInsets rowPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 8,
  );
}

/// One item in the trade table, with a bar showing its balance: right of
/// center for a surplus, left for a deficit.
class TradeItemRow extends StatelessWidget {
  final TradeItemSummary item;

  /// The biggest balance in the table, which fills the bar.
  final double largestBalance;
  final bool isSelected;
  final VoidCallback onTap;

  const TradeItemRow({
    super.key,
    required this.item,
    required this.largestBalance,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final totals = item.totals;

    return Material(
      color: isSelected ? AppColors.diamondBlueLight : AppColors.surfaceWhite,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: TradeTableLayout.rowPadding,
          child: Row(
            children: [
              MarketProductAvatar(
                showLoadingSpinner: false,
                imageUrl: item.avatarUrl,
                size: 36,
                borderRadius: 8,
                backgroundColor: AppColors.surfaceMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              _buildAmount(formatWholeCurrency(totals.exportValue)),
              _buildAmount(formatWholeCurrency(totals.importValue)),
              _buildAmount(formatSignedCurrency(totals.balance), isBold: true),
              const SizedBox(width: 10),
              _buildBalanceBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmount(String amount, {bool isBold = false}) {
    return SizedBox(
      width: TradeTableLayout.amountWidth,
      child: Text(
        amount,
        textAlign: TextAlign.right,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isBold ? FontWeight.bold : null,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildBalanceBar() {
    final balance = item.totals.balance;
    final fill = largestBalance == 0 ? 0.0 : balance.abs() / largestBalance;
    final bar = FractionallySizedBox(
      widthFactor: fill,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: balance < 0 ? TradeColors.imports : TradeColors.exports,
          borderRadius: BorderRadius.horizontal(
            left: Radius.circular(balance < 0 ? 4 : 0),
            right: Radius.circular(balance < 0 ? 0 : 4),
          ),
        ),
      ),
    );

    return SizedBox(
      width: TradeTableLayout.balanceBarWidth,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: balance < 0 ? bar : null,
            ),
          ),
          Container(width: 1, height: 20, color: AppColors.borderStrong),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: balance > 0 ? bar : null,
            ),
          ),
        ],
      ),
    );
  }
}
