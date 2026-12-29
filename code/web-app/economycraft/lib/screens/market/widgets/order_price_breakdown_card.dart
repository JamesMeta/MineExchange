import 'package:economycraft/classes/order_price_breakdown.dart';
import 'package:economycraft/classes/order_tax_rates.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Shows how taxes change an order's price: added to the total when buying
/// from a sell listing, or taken out of the payout when selling to a buy
/// listing.
class OrderPriceBreakdownCard extends StatelessWidget {
  static final _percentFormat = NumberFormat('0.##%');

  /// True when the player is buying from a sell listing.
  final bool isBuying;
  final double unitPrice;
  final int quantity;

  /// Null while loading, or when [hasError] is true.
  final OrderTaxRates? rates;
  final bool hasError;
  final VoidCallback onRetry;
  final Color accentColor;

  const OrderPriceBreakdownCard({
    super.key,
    required this.isBuying,
    required this.unitPrice,
    required this.quantity,
    required this.rates,
    required this.hasError,
    required this.onRetry,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final loadedRates = rates;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MarketTheme.borderColor),
      ),
      child:
          loadedRates != null
              ? _buildBreakdown(loadedRates)
              : hasError
              ? _buildError()
              : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildBreakdown(OrderTaxRates rates) {
    final breakdown =
        isBuying
            ? OrderPriceBreakdown.taxesAdded(
              unitPrice: unitPrice,
              quantity: quantity,
              rates: rates,
            )
            : OrderPriceBreakdown.taxesDeducted(
              unitPrice: unitPrice,
              quantity: quantity,
              rates: rates,
            );
    final listingTotal =
        isBuying ? breakdown.sellerReceives : breakdown.buyerPays;
    final sign = isBuying ? '+' : '−';

    return Column(
      children: [
        _buildLine(
          '${isBuying ? 'Items' : 'Buyer pays'} '
          '($quantity × ${formatMarketCurrency(unitPrice)})',
          formatMarketCurrency(listingTotal),
        ),
        _buildLine(
          _taxLabel('Sales tax', rates.salesTaxRate, rates.sellerColonyName),
          '$sign${formatMarketCurrency(breakdown.salesTax)}',
        ),
        _buildLine(
          _taxLabel('Tariff', rates.tariffRate, rates.buyerColonyName),
          '$sign${formatMarketCurrency(breakdown.tariffTax)}',
        ),
        const Divider(height: 20, color: MarketTheme.borderColor),
        _buildLine(
          isBuying ? 'Total cost' : 'You receive',
          formatMarketCurrency(
            isBuying ? breakdown.buyerPays : breakdown.sellerReceives,
          ),
          isTotal: true,
        ),
      ],
    );
  }

  /// For example "Sales tax (Ironhold, 5%)", or "Sales tax (none)".
  String _taxLabel(String name, double rate, String? colonyName) {
    if (rate <= 0 || colonyName == null) return '$name (none)';
    return '$name ($colonyName, ${_percentFormat.format(rate)})';
  }

  Widget _buildLine(String label, String value, {bool isTotal = false}) {
    final weight = isTotal ? FontWeight.bold : FontWeight.normal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: isTotal ? 15 : 13,
                fontWeight: weight,
                color: MarketTheme.textDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 18 : 13,
              fontWeight: weight,
              color: isTotal ? accentColor : MarketTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Taxes and tariffs could not be loaded.',
            style: TextStyle(fontSize: 13, color: MarketTheme.textDark),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}
