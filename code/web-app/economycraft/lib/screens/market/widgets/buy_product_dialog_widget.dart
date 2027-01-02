import 'dart:math' as math;

import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/order_placement_result.dart';
import 'package:economycraft/classes/order_tax_rates.dart';
import 'package:economycraft/classes/sellable_stock.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/screens/market/widgets/order_price_breakdown_card.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Dialog shown when tapping a buy-order listing (`product.isSell == false`).
/// Styled in Diamond Blue and lets the user select how many items from their
/// inventory to sell to the listing.
class BuyProductDialogWidget extends StatefulWidget {
  final Product product;

  /// What the player can sell of the listing's item.
  final SellableStock stock;

  /// Called when an order shows that the market's data is out of date.
  final VoidCallback onOutdated;

  const BuyProductDialogWidget({
    super.key,
    required this.product,
    required this.stock,
    required this.onOutdated,
  });

  @override
  State<BuyProductDialogWidget> createState() => _BuyProductDialogWidgetState();
}

class _BuyProductDialogWidgetState extends State<BuyProductDialogWidget>
    with SnackbarService {
  late int _selectedQuantity;
  OrderTaxRates? _taxRates;
  bool _taxRatesFailed = false;
  String? _orderError;

  /// The listing is no longer as shown here, so ordering again can't work or
  /// isn't safe.
  bool _isOutdated = false;

  int get _availableQuantity => widget.stock.available;

  int get _maxSellQuantity =>
      math.max(0, math.min(_availableQuantity, widget.product.quantity));

  String get _cannotSellReason {
    if (_availableQuantity > 0) {
      return 'This listing is no longer requesting any quantity.';
    }
    return widget.stock.held > 0
        ? 'You have already sold all you have of this item. Deliver it from '
            'the Orders screen.'
        : 'You do not have this item in your inventory to sell.';
  }

  @override
  void initState() {
    super.initState();
    _selectedQuantity = _maxSellQuantity > 0 ? 1 : 0;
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
    });
  }

  Future<OrderPlacementResult> _sellToListing() {
    return SupabaseHelper.order.placeOrder(
      productId: widget.product.id,
      quantity: _selectedQuantity,
      expectedPrice: widget.product.price,
    );
  }

  /// Sells the selected quantity to the listing. Closes the dialog on success;
  /// otherwise it stays open and says why.
  Future<void> _completeBuyOrder() async {
    setState(() => _orderError = null);

    final result = await _sellToListing();
    if (!mounted) return;

    if (result == OrderPlacementResult.placed) {
      showSuccessSnackbar(context, 'Sold. Deliver it from the Orders screen.');
      context.pop(true);
      return;
    }

    setState(() {
      _orderError = _errorMessage(result);
      _isOutdated = result.blocksRetry;
    });
    if (result.needsReload) widget.onOutdated();
  }

  String? _errorMessage(OrderPlacementResult result) => switch (result) {
    OrderPlacementResult.placed => null,
    OrderPlacementResult.ownListing =>
      'This is your own listing, so you can\'t sell to it.',
    OrderPlacementResult.listingRemoved =>
      'The buyer has removed this listing. Nothing was sold.',
    OrderPlacementResult.priceChanged =>
      'The price has changed and nothing was sold. Close this window and open '
          'the listing again to see the new price.',
    OrderPlacementResult.notEnoughLeft =>
      'The buyer no longer wants this many and nothing was sold. Close this '
          'window and open the listing again to see how many are left.',
    OrderPlacementResult.notEnoughItems =>
      'You don\'t have this many left to sell and nothing was sold. Close this '
          'window and open the listing again to see how many you have.',
    OrderPlacementResult.insufficientFunds =>
      'The buyer can\'t afford this many right now, so nothing was sold. Try '
          'selling fewer.',
    OrderPlacementResult.failed =>
      'The sale did not go through and nothing was sold. Please try again.',
    OrderPlacementResult.unconfirmed =>
      'We could not confirm the sale. Check your sales on the Orders screen '
          'before trying again.',
  };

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
          _selectedQuantity > 0 &&
          maxQty > 0 &&
          _taxRates != null &&
          !_isOutdated,
      onCompleteAction: _completeBuyOrder,
      errorMessage: _orderError,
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
          totalLabel: 'Before Taxes',
          maxQuantity: maxQty,
          quantity: _selectedQuantity,
          unitPrice: widget.product.price,
          accentColor: MarketTheme.emeraldGreen,
          lightTintColor: MarketTheme.emeraldGreenLight,
          darkAccentColor: MarketTheme.emeraldGreenDark,
          disabledMessage: _cannotSellReason,
          onQuantityChanged: (value) {
            setState(() => _selectedQuantity = value);
          },
        ),
        const SizedBox(height: 16),
        OrderPriceBreakdownCard(
          isBuying: false,
          unitPrice: widget.product.price,
          quantity: _selectedQuantity,
          rates: _taxRates,
          hasError: _taxRatesFailed,
          onRetry: _loadTaxRates,
          accentColor: MarketTheme.emeraldGreenDark,
        ),
      ],
    );
  }

  Widget _buildUserInventoryCard() {
    final int availableQuantity = _availableQuantity;
    final int fulfillableQuantity = _maxSellQuantity;
    final bool hasItems = availableQuantity > 0;
    final bool canFulfillAll = availableQuantity >= widget.product.quantity;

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
                      ? '${widget.stock.summary} '
                          '(can fulfill $fulfillableQuantity of ${widget.product.quantity})'
                      : '${widget.stock.summary}.',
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
              'x$availableQuantity',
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
