import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/order_price_breakdown.dart';
import 'package:economycraft/classes/order_tax_rates.dart';
import 'package:economycraft/classes/usual_price.dart';

/// A listing as the signed-in player sees it on the market.
class MarketListing {
  final Product product;

  /// Whether the player posted it.
  final bool isOwn;

  /// The rates if the player orders from it. Null if they could not be loaded
  /// or the player can't order from it.
  final OrderTaxRates? taxRates;

  /// Null if it could not be loaded or the item has no recent sales.
  final UsualPrice? usualPrice;

  const MarketListing({
    required this.product,
    this.isOwn = false,
    this.taxRates,
    this.usualPrice,
  });

  /// What one item costs the player, or pays them on a wanted listing, after
  /// taxes. The listed price when [taxRates] is null.
  double get finalPrice {
    final breakdown = _breakdown;
    if (breakdown == null) return product.price;
    return product.isSell ? breakdown.buyerPays : breakdown.sellerReceives;
  }

  /// How far the price is from what the item usually sells for, in whole
  /// percent, or null if that is unknown.
  int? get percentFromUsual {
    // Sales are recorded before tax, as what the seller received. On a wanted
    // listing that is only known together with the taxes.
    final price = product.isSell ? product.price : _breakdown?.sellerReceives;
    return price == null ? null : usualPrice?.percentDifference(price);
  }

  /// Whether [query], in lower case, is in the listing's title, its item's
  /// name or its Minecraft tag.
  bool matches(String query) {
    return [
      product.name,
      product.marketItem.name,
      product.marketItem.minecraftTag,
    ].any((text) => text.toLowerCase().contains(query));
  }

  OrderPriceBreakdown? get _breakdown {
    final rates = taxRates;
    if (rates == null) return null;
    return product.isSell
        ? OrderPriceBreakdown.taxesAdded(
          unitPrice: product.price,
          quantity: 1,
          rates: rates,
        )
        : OrderPriceBreakdown.taxesDeducted(
          unitPrice: product.price,
          quantity: 1,
          rates: rates,
        );
  }
}
