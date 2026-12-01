import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';

/// List tile for a sell listing (`product.isSell == true`), styled in Emerald Green.
class SellProductListTileWidget extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const SellProductListTileWidget({
    super.key,
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MarketProductListTileShell(
      product: product,
      playerRoleLabel: 'Seller',
      quantityLabel: 'Available',
      accentColor: MarketTheme.emeraldGreen,
      lightTintColor: MarketTheme.emeraldGreenLight,
      darkAccentColor: MarketTheme.emeraldGreenDark,
      onTap: onTap,
    );
  }
}
