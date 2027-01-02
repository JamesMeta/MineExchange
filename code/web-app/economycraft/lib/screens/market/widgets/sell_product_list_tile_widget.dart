import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';

/// List tile for a sell listing (`product.isSell == true`), styled in Emerald Green.
class SellProductListTileWidget extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  final bool isOwnListing;

  const SellProductListTileWidget({
    super.key,
    required this.product,
    required this.onTap,
    this.isOwnListing = false,
  });

  @override
  Widget build(BuildContext context) {
    return MarketProductListTileShell(
      product: product,
      playerRoleLabel: 'Seller',
      quantityLabel: 'Available',
      accentColor: MarketTheme.diamondBlue,
      lightTintColor: MarketTheme.diamondBlueLight,
      darkAccentColor: MarketTheme.diamondBlueDark,
      onTap: onTap,
      isOwnListing: isOwnListing,
    );
  }
}
