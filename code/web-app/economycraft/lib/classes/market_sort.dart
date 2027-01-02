import 'package:economycraft/classes/market_listing.dart';

/// Orders the market's listings can be shown in.
enum MarketSort {
  newest('Newest'),
  lowestPrice('Lowest price'),
  highestPrice('Highest price'),
  itemName('Item name');

  final String label;

  const MarketSort(this.label);

  /// Sorted copy of [listings], which must be newest first. Listings with
  /// nothing left always come last, and equal ones stay newest first.
  List<MarketListing> apply(List<MarketListing> listings) {
    final indexed =
        listings.indexed.toList()..sort((a, b) {
          final (indexA, listingA) = a;
          final (indexB, listingB) = b;
          final soldOutA = listingA.product.isSoldOut;
          if (soldOutA != listingB.product.isSoldOut) return soldOutA ? 1 : -1;

          final order = _compare(listingA, listingB);
          return order != 0 ? order : indexA.compareTo(indexB);
        });
    return [for (final (_, listing) in indexed) listing];
  }

  int _compare(MarketListing a, MarketListing b) => switch (this) {
    newest => 0,
    lowestPrice => a.finalPrice.compareTo(b.finalPrice),
    highestPrice => b.finalPrice.compareTo(a.finalPrice),
    itemName => _nameOf(a).compareTo(_nameOf(b)),
  };

  String _nameOf(MarketListing listing) =>
      listing.product.marketItem.name.toLowerCase();
}
