import 'dart:math' as math;

import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/order_placement_result.dart';
import 'package:economycraft/classes/order_price_breakdown.dart';
import 'package:economycraft/classes/order_tax_rates.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/screens/market/widgets/order_price_breakdown_card.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Dialog shown when tapping a sell listing (`product.isSell == true`).
/// Styled in Emerald Green and lets the user select how many items to buy,
/// capped by the listing quantity or what the user can afford.
class SellProductDialogWidget extends StatefulWidget {
  final Product product;

  /// The balance if it has already loaded.
  final double? userBalance;

  /// The latest balance. Resolves to null if it could not be loaded.
  final Future<double?> userBalanceFuture;

  const SellProductDialogWidget({
    super.key,
    required this.product,
    required this.userBalance,
    required this.userBalanceFuture,
  });

  @override
  State<SellProductDialogWidget> createState() =>
      _SellProductDialogWidgetState();
}

class _SellProductDialogWidgetState extends State<SellProductDialogWidget>
    with SnackbarService {
  /// Null while loading, or if it failed to.
  double? _userBalance;
  bool _balanceFailed = false;
  late int _selectedQuantity;
  OrderTaxRates? _taxRates;
  bool _taxRatesFailed = false;

  /// What [quantity] items cost with taxes, or without them until the rates
  /// have loaded.
  double _totalCostOf(int quantity) {
    return OrderPriceBreakdown.taxesAdded(
      unitPrice: widget.product.price,
      quantity: quantity,
      rates: _taxRates ?? const OrderTaxRates(salesTaxRate: 0, tariffRate: 0),
    ).buyerPays;
  }

  int get _maxAffordable {
    if (widget.product.price <= 0) {
      return widget.product.quantity > 0 ? widget.product.quantity : 0;
    }
    final balance = _userBalance;
    if (balance == null || balance <= 0) return 0;
    final rates = _taxRates;
    final taxFactor =
        rates == null ? 1 : 1 + rates.salesTaxRate + rates.tariffRate;
    // Start one above the estimate, since rounding to cents can go either way
    var quantity = (balance / (widget.product.price * taxFactor)).floor() + 1;
    while (quantity > 0 && _totalCostOf(quantity) > balance) {
      quantity--;
    }
    return quantity;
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
    _syncBalance();
    _loadTaxRates();
  }

  /// Loads the taxes for this trade. The order can't be placed until they are
  /// shown.
  Future<void> _loadTaxRates() async {
    if (_taxRatesFailed) setState(() => _taxRatesFailed = false);
    final rates = await OrderTaxRates.loadForListing(widget.product);
    if (!mounted) return;
    setState(() {
      _taxRates = rates;
      _taxRatesFailed = rates == null;
      _limitSelectedQuantity();
    });
  }

  /// Keeps the quantity within what the player can afford, after the balance
  /// or the taxes have changed.
  void _limitSelectedQuantity() {
    final int maxQty = _maxBuyQuantity;
    _selectedQuantity =
        maxQty <= 0 ? 0 : _selectedQuantity.clamp(1, maxQty).toInt();
  }

  Future<void> _syncBalance() async {
    final latestBalance = await widget.userBalanceFuture;
    if (!mounted) return;
    setState(() {
      _userBalance = latestBalance;
      _balanceFailed = latestBalance == null;
      _limitSelectedQuantity();
    });
  }

  /// Why nothing can be bought right now.
  String get _cannotBuyReason {
    if (widget.product.quantity <= 0) {
      return 'This listing is currently out of stock.';
    }
    if (_balanceFailed) {
      return 'Could not load your balance. Refresh the market and try again.';
    }
    if (_userBalance == null) return 'Loading your balance...';
    return 'Your balance is too low to purchase 1 of this item.';
  }

  /// Buys the selected quantity. If the purchase is refused the dialog stays
  /// open so the player can try again. Otherwise it closes and the market
  /// reloads.
  Future<void> _completeSellOrder() async {
    final result = await _purchaseProduct();
    if (!mounted) return;

    switch (result) {
      case OrderPlacementResult.placed:
        showSuccessSnackbar(context, 'Order Placed Successfully!');
      case OrderPlacementResult.priceChanged:
        showWarningSnackbar(
          context,
          'The price of this listing just changed, so you were not charged. '
          'Open it again to see the new price.',
          duration: const Duration(seconds: 6),
        );
      case OrderPlacementResult.failed:
        showErrorSnackbar(context, 'Purchase failed. Please try again.');
        return;
      case OrderPlacementResult.unconfirmed:
        showErrorSnackbar(
          context,
          'We could not confirm the purchase. Check your purchases on the '
          'Orders screen before trying again.',
          duration: const Duration(seconds: 8),
        );
    }
    context.pop(true);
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
      isActionEnabled: maxQty > 0 && _userBalance != null && _taxRates != null,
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
          totalLabel: 'Before Taxes',
          maxQuantity: maxQty,
          quantity: _selectedQuantity,
          unitPrice: widget.product.price,
          accentColor: MarketTheme.diamondBlue,
          lightTintColor: MarketTheme.diamondBlueLight,
          darkAccentColor: MarketTheme.diamondBlueDark,
          disabledMessage: _cannotBuyReason,
          onQuantityChanged: (value) {
            setState(() => _selectedQuantity = value);
          },
        ),
        const SizedBox(height: 16),
        OrderPriceBreakdownCard(
          isBuying: true,
          unitPrice: widget.product.price,
          quantity: _selectedQuantity,
          rates: _taxRates,
          hasError: _taxRatesFailed,
          onRetry: _loadTaxRates,
          accentColor: MarketTheme.diamondBlueDark,
        ),
      ],
    );
  }

  Widget _buildBalanceCard() {
    final balance = _userBalance;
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
                      : balance == null
                      ? _cannotBuyReason
                      : 'Insufficient funds for 1 item (${formatMarketCurrency(_totalCostOf(1))})',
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
              balance != null
                  ? formatMarketCurrency(balance)
                  : _balanceFailed
                  ? 'Unavailable'
                  : '...',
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

  Future<OrderPlacementResult> _purchaseProduct() {
    return SupabaseHelper.order.placeOrder(
      productId: widget.product.id,
      quantity: _selectedQuantity,
      expectedPrice: widget.product.price,
    );
  }
}
