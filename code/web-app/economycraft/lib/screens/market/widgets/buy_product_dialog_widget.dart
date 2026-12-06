import 'dart:math' as math;

import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Dialog shown when tapping a buy-order listing (`product.isSell == false`).
/// Styled in Diamond Blue and lets the user select how many items from their
/// inventory to sell to the listing.
class BuyProductDialogWidget extends StatefulWidget {
  final Product product;
  final InventoryItem? userInventoryItem;

  const BuyProductDialogWidget({
    super.key,
    required this.product,
    required this.userInventoryItem,
  });

  @override
  State<BuyProductDialogWidget> createState() => _BuyProductDialogWidgetState();
}

class _BuyProductDialogWidgetState extends State<BuyProductDialogWidget> {
  late int _selectedQuantity;

  int get _ownedQuantity => widget.userInventoryItem?.quantity ?? 0;

  int get _maxSellQuantity => math
      .min(_ownedQuantity, widget.product.quantity)
      .clamp(0, widget.product.quantity > 0 ? widget.product.quantity : 0);

  @override
  void initState() {
    super.initState();
    _selectedQuantity = _maxSellQuantity > 0 ? 1 : 0;
  }

  /// Blank action handler for fulfilling a buy listing.
  Future<void> _completeBuyOrder() async {
    final productId = widget.product.id;
    final quantity = _selectedQuantity;

    final result = await SupabaseHelper.order.createProductSellOrder({
      productId: quantity,
    });

    if (!mounted) return;
    if (result) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Successfully fulfilled the buy listing!'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop(
          true,
        ); // Close the dialog and return true to indicate success.
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to fulfill the buy listing.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final int maxQty = _maxSellQuantity;

    return MarketDialogFrame(
      title: widget.product.name,
      badgeLabel: 'Buy Listing • Wants ${widget.product.quantity}',
      accentColor: MarketTheme.emeraldGreen,
      lightTintColor: MarketTheme.emeraldGreenLight,
      darkAccentColor: MarketTheme.emeraldGreenDark,
      actionLabel: 'Sell Item',
      actionIcon: Icons.sell_outlined,
      isActionEnabled:
          _ownedQuantity > 0 && _selectedQuantity > 0 && maxQty > 0,
      onCompleteAction: _completeBuyOrder,
      bodyChildren: [
        MarketDialogProductSummary(
          product: widget.product,
          playerRoleLabel: 'Buyer',
          quantityLabel: 'Requested Qty',
          lightTintColor: MarketTheme.emeraldGreenLight,
          darkAccentColor: MarketTheme.emeraldGreenDark,
        ),
        const SizedBox(height: 16),
        _buildUserInventoryCard(),
        const SizedBox(height: 20),
        MarketPriceHistoryChart(
          marketItem: widget.product.marketItem,
          accentColor: MarketTheme.emeraldGreen,
        ),
        const SizedBox(height: 16),
        MarketQuantitySelector(
          title: 'Quantity to Sell',
          totalLabel: 'Total Payout',
          maxQuantity: maxQty,
          quantity: _selectedQuantity,
          unitPrice: widget.product.price,
          accentColor: MarketTheme.emeraldGreen,
          lightTintColor: MarketTheme.emeraldGreenLight,
          darkAccentColor: MarketTheme.emeraldGreenDark,
          disabledMessage:
              _ownedQuantity <= _selectedQuantity
                  ? 'You do not have enough of this item in your inventory to sell.'
                  : 'This listing is no longer requesting any quantity.',
          onQuantityChanged: (value) {
            setState(() => _selectedQuantity = value);
          },
        ),
      ],
    );
  }

  Widget _buildUserInventoryCard() {
    final int ownedQuantity = _ownedQuantity;
    final int fulfillableQuantity = _maxSellQuantity;
    final bool hasItems = ownedQuantity > 0;
    final bool canFulfillAll = ownedQuantity >= widget.product.quantity;

    final Color bgColor =
        hasItems
            ? (canFulfillAll
                ? MarketTheme.emeraldGreenLight
                : MarketTheme.warningAmberLight)
            : Colors.grey.shade100;
    final Color accentColor =
        hasItems
            ? (canFulfillAll
                ? MarketTheme.emeraldGreenDark
                : MarketTheme.warningAmber)
            : Colors.grey.shade600;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              hasItems ? Icons.inventory_2 : Icons.inventory_2_outlined,
              color: accentColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Inventory (${widget.product.marketItem.name})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: MarketTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasItems
                      ? 'You have $ownedQuantity available to sell '
                          '(can fulfill $fulfillableQuantity of ${widget.product.quantity})'
                      : 'You currently have 0 of this item to sell.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'x$ownedQuantity',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
