import 'dart:math' as math;

import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Dialog shown when tapping a sell listing (`product.isSell == true`).
/// Styled in Emerald Green and lets the user select how many items to buy,
/// capped by the listing quantity or what the user can afford.
class SellProductDialogWidget extends StatefulWidget {
  final Product product;
  final double userBalance;
  final Future<double>? userBalanceFuture;

  const SellProductDialogWidget({
    super.key,
    required this.product,
    required this.userBalance,
    this.userBalanceFuture,
  });

  @override
  State<SellProductDialogWidget> createState() =>
      _SellProductDialogWidgetState();
}

class _SellProductDialogWidgetState extends State<SellProductDialogWidget> {
  late double _userBalance;
  late int _selectedQuantity;

  int get _maxAffordable {
    if (widget.product.price <= 0) {
      return widget.product.quantity > 0 ? widget.product.quantity : 0;
    }
    if (_userBalance <= 0) return 0;
    return (_userBalance / widget.product.price).floor();
  }

  int get _maxBuyQuantity {
    final int available =
        widget.product.quantity > 0 ? widget.product.quantity : 0;
    return math.min(available, _maxAffordable).clamp(0, available);
  }

  @override
  void initState() {
    super.initState();
    _userBalance = widget.userBalance;
    _selectedQuantity = _maxBuyQuantity > 0 ? 1 : 0;
    _syncBalanceIfNeeded();
  }

  Future<void> _syncBalanceIfNeeded() async {
    final future = widget.userBalanceFuture;
    if (future == null) return;
    try {
      final latestBalance = await future;
      if (!mounted) return;
      setState(() {
        _userBalance = latestBalance;
        final int maxQty = _maxBuyQuantity;
        if (maxQty <= 0) {
          _selectedQuantity = 0;
        } else if (_selectedQuantity <= 0 || _selectedQuantity > maxQty) {
          _selectedQuantity = _selectedQuantity <= 0 ? 1 : maxQty;
        }
      });
    } catch (_) {
      // Keep initial balance if future fails.
    }
  }

  /// Blank action handler for purchasing a sell listing.
  Future<void> _completeSellOrder() async {
    final result = await _purchaseProduct();

    if (!mounted) return;
    if (result) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order Placed Successfully!'),
          duration: Duration(seconds: 2),
        ),
      );

      context.pop(
        true,
      ); // Close the dialog and return true to indicate success.
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Purchase failed. Please try again.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final int maxQty = _maxBuyQuantity;

    return MarketDialogFrame(
      title: widget.product.name,
      badgeLabel: 'For Sale • ${widget.product.quantity} available',
      accentColor: MarketTheme.diamondBlue,
      lightTintColor: MarketTheme.diamondBlueLight,
      darkAccentColor: MarketTheme.diamondBlueDark,
      actionLabel: 'Buy Item',
      actionIcon: Icons.shopping_cart_checkout,
      isActionEnabled: maxQty > 0,
      onCompleteAction: _completeSellOrder,
      bodyChildren: [
        MarketDialogProductSummary(
          product: widget.product,
          playerRoleLabel: 'Seller',
          quantityLabel: 'Available Qty',
          lightTintColor: MarketTheme.diamondBlueLight,
          darkAccentColor: MarketTheme.diamondBlueDark,
        ),
        const SizedBox(height: 16),
        _buildBalanceCard(),
        const SizedBox(height: 20),
        MarketPriceHistoryChart(
          marketItem: widget.product.marketItem,
          accentColor: MarketTheme.diamondBlue,
        ),
        const SizedBox(height: 16),
        MarketQuantitySelector(
          title: 'Quantity to Buy',
          totalLabel: 'Total Cost',
          maxQuantity: maxQty,
          quantity: _selectedQuantity,
          unitPrice: widget.product.price,
          accentColor: MarketTheme.diamondBlue,
          lightTintColor: MarketTheme.diamondBlueLight,
          darkAccentColor: MarketTheme.diamondBlueDark,
          disabledMessage:
              widget.product.quantity <= 0
                  ? 'This listing is currently out of stock.'
                  : 'Your balance is too low to purchase 1 of this item.',
          onQuantityChanged: (value) {
            setState(() => _selectedQuantity = value);
          },
        ),
      ],
    );
  }

  Widget _buildBalanceCard() {
    final bool canAffordOne = _maxBuyQuantity > 0;
    final Color bgColor =
        canAffordOne ? MarketTheme.diamondBlueLight : Colors.grey.shade100;
    final Color accentColor =
        canAffordOne ? MarketTheme.diamondBlueDark : Colors.grey.shade600;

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
              Icons.account_balance_wallet_outlined,
              color: accentColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Purchasing Power',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: MarketTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  canAffordOne
                      ? 'You can buy up to $_maxBuyQuantity of ${widget.product.quantity} listed'
                      : 'Insufficient funds for 1 item (${formatMarketCurrency(widget.product.price)})',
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
              formatMarketCurrency(_userBalance),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _purchaseProduct() async {
    final productId = widget.product.id;
    final quantity = _selectedQuantity;

    final success = await SupabaseHelper.order.createProductBuyOrder({
      productId: quantity,
    });
    return success;
  }
}
