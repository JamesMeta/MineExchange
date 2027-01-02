import 'package:economycraft/classes/ad_campaign_order.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Shows how a campaign's price adds up: cost per day times days, and how
/// much of the total is the population surcharge.
class CampaignCostBreakdown extends StatelessWidget {
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  final AdCampaignOrder order;

  const CampaignCostBreakdown({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final surchargePercent = ((order.populationFactor - 1) * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _buildLine('Cost per day', _currencyFormat.format(order.dailyCost)),
          _buildLine('Days', '× ${order.days}'),
          const Divider(height: 18, color: AppColors.divider),
          _buildLine(
            'Total',
            _currencyFormat.format(order.totalCost),
            isBold: true,
            valueColor: AppColors.emeraldGreenDark,
            fontSize: 18,
          ),
          _buildLine(
            'Includes population surcharge: ${order.population} AI '
            'citizens (+$surchargePercent%)',
            _currencyFormat.format(order.populationSurchargeTotal),
            fontSize: 13,
          ),
        ],
      ),
    );
  }

  Widget _buildLine(
    String label,
    String value, {
    bool isBold = false,
    Color valueColor = AppColors.textPrimary,
    double fontSize = 14,
  }) {
    final weight = isBold ? FontWeight.bold : FontWeight.normal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: weight,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: weight,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
