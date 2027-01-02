import 'package:economycraft/classes/market_listing.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/sellable_stock.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';

/// List tile for a Wanted listing (`product.isSell == false`), styled in
/// Emerald Green.
/// Displays whether the player's inventory can fulfill any of the requested quantity.
class BuyProductListTileWidget extends StatelessWidget {
  final MarketListing listing;
  final SellableStock stock;
  final VoidCallback onTap;

  const BuyProductListTileWidget({
    super.key,
    required this.listing,
    required this.stock,
    required this.onTap,
  });

  Product get product => listing.product;

  @override
  Widget build(BuildContext context) {
    return MarketProductListTileShell(
      listing: listing,
      playerRoleLabel: 'Buyer',
      quantityLabel: 'Requested',
      accentColor: MarketTheme.emeraldGreen,
      lightTintColor: MarketTheme.emeraldGreenLight,
      darkAccentColor: MarketTheme.emeraldGreenDark,
      onTap: onTap,
      // Only useful when the player can sell to this listing
      extraBadge:
          listing.isOwn || product.isSoldOut
              ? null
              : _buildInventoryFulfillmentBadge(),
    );
  }

  Widget _buildInventoryFulfillmentBadge() {
    final int availableQuantity = stock.available;
    final int fulfillableQuantity =
        availableQuantity > product.quantity
            ? product.quantity
            : availableQuantity;

    if (availableQuantity <= 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined, size: 12, color: Colors.grey[600]),
            const SizedBox(width: 4),
            Text(
              stock.held > 0 ? 'None left to sell' : 'None in inventory',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    final bool canFulfillAll = availableQuantity >= product.quantity;
    final Color bgColor =
        canFulfillAll
            ? MarketTheme.diamondBlueLight
            : MarketTheme.warningAmberLight;
    final Color textColor =
        canFulfillAll ? MarketTheme.emeraldGreenDark : MarketTheme.warningAmber;
    final IconData icon =
        canFulfillAll ? Icons.check_circle_outline : Icons.inventory_2_outlined;
    final String label =
        canFulfillAll
            ? 'Can fulfill all ($availableQuantity available)'
            : 'Can fulfill $fulfillableQuantity / ${product.quantity} ($availableQuantity available)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
