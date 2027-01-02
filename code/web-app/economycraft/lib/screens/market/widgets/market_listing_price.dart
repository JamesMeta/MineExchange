import 'package:economycraft/classes/market_listing.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';

/// What one item of a listing costs the player, or pays them, after taxes,
/// with the listed price below it when that differs.
class MarketListingPrice extends StatelessWidget {
  final MarketListing listing;
  final Color color;

  const MarketListingPrice({
    super.key,
    required this.listing,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final listedPrice = _listedPrice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formatMarketCurrency(listing.finalPrice),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        _buildNote(_priceLabel),
        if (listedPrice != null) _buildNote(listedPrice),
      ],
    );
  }

  String get _priceLabel {
    final rates = listing.taxRates;
    if (rates == null) return 'per item, before tax';
    if (!listing.product.isSell) return 'you receive per item';
    return rates.salesTaxRate + rates.tariffRate > 0
        ? 'per item, with tax'
        : 'per item, no tax';
  }

  /// Null when no tax changes the price.
  String? get _listedPrice {
    final product = listing.product;
    if (listing.finalPrice == product.price) return null;

    final price = formatMarketCurrency(product.price);
    return product.isSell ? '$price before tax' : 'Buyer pays $price';
  }

  Widget _buildNote(String text) {
    return Text(text, style: TextStyle(fontSize: 11, color: Colors.grey[600]));
  }
}
