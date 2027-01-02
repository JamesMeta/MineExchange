import 'package:economycraft/classes/market_listing.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';

/// List tile for a For Sale listing (`product.isSell == true`), styled in
/// Diamond Blue.
class SellProductListTileWidget extends StatelessWidget {
  final MarketListing listing;
  final VoidCallback onTap;

  const SellProductListTileWidget({
    super.key,
    required this.listing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MarketProductListTileShell(
      listing: listing,
      playerRoleLabel: 'Seller',
      quantityLabel: 'Available',
      accentColor: MarketTheme.diamondBlue,
      lightTintColor: MarketTheme.diamondBlueLight,
      darkAccentColor: MarketTheme.diamondBlueDark,
      onTap: onTap,
    );
  }
}
