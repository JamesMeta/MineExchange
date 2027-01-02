import 'dart:math' as math;

import 'package:economycraft/classes/blockhut.dart';
import 'package:economycraft/classes/hut_purchase_result.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Lets the colony owner pick how many of a blockhut to buy, then buys them.
///
/// The money is taken from the owner's balance and goes to no one. The huts
/// go to the owner's inventory to withdraw in-game.
///
/// Pops `true` once the purchase succeeds, or nothing if cancelled.
class BlockhutPurchaseDialog extends StatefulWidget {
  /// The most huts bought at once: one Minecraft stack. Also enforced by
  /// `buy_hut` in the database.
  static const int maxQuantityPerPurchase = 64;

  final Blockhut blockhut;
  final int ownedQuantity;

  /// Loads the owner's current balance, or null if it could not be loaded.
  final Future<double?> Function() loadBalance;

  /// Buys [quantity] of the hut.
  final Future<HutPurchaseResult> Function(int quantity) onPurchase;

  const BlockhutPurchaseDialog({
    super.key,
    required this.blockhut,
    required this.ownedQuantity,
    required this.loadBalance,
    required this.onPurchase,
  });

  @override
  State<BlockhutPurchaseDialog> createState() => _BlockhutPurchaseDialogState();
}

class _BlockhutPurchaseDialogState extends State<BlockhutPurchaseDialog> {
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  double? _balance;
  bool _isLoadingBalance = true;
  int _quantity = 0;
  String? _purchaseError;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  // ── Amounts ────────────────────────────────────────────────────────────────

  double get _total => widget.blockhut.price * _quantity;

  /// How many the owner can afford, capped at one stack.
  int get _maxQuantity {
    final balance = _balance;
    if (balance == null || widget.blockhut.price <= 0) return 0;
    final affordable = (balance / widget.blockhut.price).floor();
    return math.min(affordable, BlockhutPurchaseDialog.maxQuantityPerPurchase);
  }

  bool get _canPurchase =>
      _quantity > 0 && _quantity <= _maxQuantity && _total <= (_balance ?? 0);

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _loadBalance() async {
    final balance = await widget.loadBalance();
    if (!mounted) return;
    setState(() {
      _balance = balance;
      _isLoadingBalance = false;
      _quantity = _maxQuantity > 0 ? 1 : 0;
    });
  }

  Future<void> _purchase() async {
    setState(() => _purchaseError = null);

    final result = await widget.onPurchase(_quantity);
    if (!mounted) return;

    if (result == HutPurchaseResult.purchased) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _purchaseError = _errorMessage(result));

    // The balance shown is out of date, or may be
    if (result == HutPurchaseResult.insufficientFunds ||
        result == HutPurchaseResult.unconfirmed) {
      await _loadBalance();
    }
  }

  String? _errorMessage(HutPurchaseResult result) => switch (result) {
    HutPurchaseResult.purchased => null,
    HutPurchaseResult.insufficientFunds =>
      'You don\'t have enough money for this purchase.',
    HutPurchaseResult.priceChanged =>
      'The price has changed and you were not charged. Close this window to '
          'see the new price.',
    HutPurchaseResult.failed =>
      'The purchase did not go through and you were not charged. '
          'Please try again.',
    HutPurchaseResult.unconfirmed =>
      'We could not confirm whether the purchase went through. Check your '
          'balance and inventory before trying again.',
  };

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return MarketDialogFrame(
      title: widget.blockhut.name,
      badgeLabel:
          'Blockhut • ${_currencyFormat.format(widget.blockhut.price)} each',
      accentColor: AppColors.emeraldGreen,
      lightTintColor: AppColors.emeraldGreenLight,
      darkAccentColor: AppColors.emeraldGreenDark,
      actionLabel: 'Buy',
      actionIcon: Icons.shopping_cart_checkout,
      isActionEnabled: _canPurchase,
      onCompleteAction: _purchase,
      bodyChildren: [
        _buildSummary(),
        const SizedBox(height: 16),
        _buildBalanceCard(),
        const SizedBox(height: 16),
        MarketQuantitySelector(
          title: 'Quantity to Buy',
          totalLabel: 'Total Cost',
          maxQuantity: _maxQuantity,
          quantity: _quantity,
          unitPrice: widget.blockhut.price,
          accentColor: AppColors.emeraldGreen,
          lightTintColor: AppColors.emeraldGreenLight,
          darkAccentColor: AppColors.emeraldGreenDark,
          disabledMessage: _disabledMessage,
          onQuantityChanged: (value) => setState(() => _quantity = value),
        ),
        if (_purchaseError != null) ...[
          const SizedBox(height: 12),
          Text(
            _purchaseError!,
            style: const TextStyle(fontSize: 13, color: AppColors.errorRedDark),
          ),
        ],
      ],
    );
  }

  String get _disabledMessage {
    if (_isLoadingBalance) return 'Loading your balance…';
    if (_balance == null) return 'Your balance could not be loaded.';
    return 'You don\'t have enough money to buy this hut.';
  }

  /// Picture, tag and how many the owner already holds.
  Widget _buildSummary() {
    return Row(
      children: [
        MarketProductAvatar(
          imageUrl: widget.blockhut.avatarUrl,
          backgroundColor: AppColors.surfaceLight,
          size: 72,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.blockhut.minecraftTag,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'You hold ${widget.ownedQuantity} in your inventory',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Bought huts go to your inventory. Withdraw them in-game.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Current balance and what's left after this purchase.
  Widget _buildBalanceCard() {
    final balance = _balance;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child:
          _isLoadingBalance
              ? const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
              : Row(
                children: [
                  Expanded(
                    child: _buildBalanceFigure(
                      'Your balance',
                      balance == null ? '—' : _currencyFormat.format(balance),
                      AppColors.textPrimary,
                    ),
                  ),
                  Expanded(
                    child: _buildBalanceFigure(
                      'After purchase',
                      balance == null
                          ? '—'
                          : _currencyFormat.format(balance - _total),
                      AppColors.emeraldGreenDark,
                    ),
                  ),
                ],
              ),
    );
  }

  Widget _buildBalanceFigure(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
