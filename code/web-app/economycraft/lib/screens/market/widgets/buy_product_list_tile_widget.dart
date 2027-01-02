import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';

/// List tile for a buy-order listing (`product.isSell == false`), styled in Diamond Blue.
/// Displays whether the player's inventory can fulfill any of the requested quantity.
class BuyProductListTileWidget extends StatelessWidget {
  final Product product;
  final InventoryItem? userInventoryItem;
  final VoidCallback onTap;
  final bool isOwnListing;

  const BuyProductListTileWidget({
    super.key,
    required this.product,
    required this.userInventoryItem,
    required this.onTap,
    this.isOwnListing = false,
  });

  @override
  Widget build(BuildContext context) {
    return MarketProductListTileShell(
      product: product,
      playerRoleLabel: 'Buyer',
      quantityLabel: 'Requested',
      accentColor: MarketTheme.emeraldGreen,
      lightTintColor: MarketTheme.emeraldGreenLight,
      darkAccentColor: MarketTheme.emeraldGreenDark,
      onTap: onTap,
      isOwnListing: isOwnListing,
      // Only useful when the player can sell to this listing
      extraBadge:
          isOwnListing || product.isSoldOut
              ? null
              : _buildInventoryFulfillmentBadge(),
    );
  }

  Widget _buildInventoryFulfillmentBadge() {
    final int ownedQuantity = userInventoryItem?.quantity ?? 0;
    final int fulfillableQuantity =
        ownedQuantity > product.quantity ? product.quantity : ownedQuantity;

    if (ownedQuantity <= 0) {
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
              'None in inventory',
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

    final bool canFulfillAll = ownedQuantity >= product.quantity;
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
            ? 'Can fulfill all ($ownedQuantity owned)'
            : 'Can fulfill $fulfillableQuantity / ${product.quantity} ($ownedQuantity owned)';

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
