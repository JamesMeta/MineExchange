import 'package:economycraft/classes/listing_details_controller.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The most a new buy listing can cost, next to the player's balance. Taxes
/// come out of the listing price, so they don't add to it.
class BuyListingCostCard extends StatefulWidget {
  final ListingDetailsController details;

  /// Loads the player's balance, or null if it could not be loaded.
  final Future<double?> Function() loadBalance;

  const BuyListingCostCard({
    super.key,
    required this.details,
    required this.loadBalance,
  });

  @override
  State<BuyListingCostCard> createState() => _BuyListingCostCardState();
}

class _BuyListingCostCardState extends State<BuyListingCostCard> {
  double? _balance;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    final balance = await widget.loadBalance();
    if (!mounted) return;
    setState(() {
      _balance = balance;
      _isLoading = false;
    });
  }

  /// Null until a price and quantity are filled in.
  double? get _total {
    final price = widget.details.price;
    final quantity = widget.details.quantity;
    if (price == null || quantity == null) return null;
    return (price * quantity * 100).roundToDouble() / 100;
  }

  String get _balanceText {
    if (_isLoading) return 'Loading…';
    final balance = _balance;
    return balance == null ? 'Could not load' : formatMarketCurrency(balance);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.details.priceField,
        widget.details.quantityField,
      ]),
      builder: (context, _) => _buildCard(),
    );
  }

  Widget _buildCard() {
    final total = _total;
    final balance = _balance;
    final isOverBalance = total != null && balance != null && total > balance;
    final theme =
        isOverBalance ? AppColorThemes.warning : AppColorThemes.emerald;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.light,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRow(
            'Total cost',
            total == null ? '—' : formatMarketCurrency(total),
          ),
          const SizedBox(height: 4),
          _buildRow('Your balance', _balanceText),
          const SizedBox(height: 8),
          Text(
            isOverBalance
                ? 'This is more than you have. You can still post it, but '
                    'players can only sell you what you can pay for.'
                : 'You pay when a player sells to you, not when you post.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
