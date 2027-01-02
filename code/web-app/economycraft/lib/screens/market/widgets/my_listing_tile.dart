import 'package:economycraft/classes/my_listing.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One of the player's own listings, with buttons to edit and remove it.
class MyListingTile extends StatefulWidget {
  final MyListing listing;
  final VoidCallback onEdit;
  final Future<void> Function() onRemove;

  const MyListingTile({
    super.key,
    required this.listing,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  State<MyListingTile> createState() => _MyListingTileState();
}

class _MyListingTileState extends State<MyListingTile> {
  bool _isRemoving = false;

  AppColorTheme get _theme =>
      widget.listing.product.isSell
          ? AppColorThemes.diamond
          : AppColorThemes.emerald;

  Future<void> _handleRemove() async {
    setState(() => _isRemoving = true);
    await widget.onRemove();
    if (mounted) setState(() => _isRemoving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          MarketProductAvatar(
            imageUrl: widget.listing.product.marketItem.avatarUrl,
            backgroundColor: _theme.light,
          ),
          const SizedBox(width: 16),
          Expanded(child: _buildDetails()),
          const SizedBox(width: 16),
          _buildActions(),
        ],
      ),
    );
  }

  Widget _buildDetails() {
    final product = widget.listing.product;
    final openQuantity = widget.listing.openOrderQuantity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              product.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            if (product.name != product.marketItem.name)
              _buildBadge(product.marketItem.name, _theme),
            if (widget.listing.hasNoneLeft)
              _buildBadge(
                product.isSell ? 'Sold out' : 'Fulfilled',
                AppColorThemes.warning,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${formatMarketCurrency(product.price)} each · '
          '${product.quantity} left',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: _theme.dark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          [
            'Posted ${formatListingTimestamp(product.createdAt)}',
            if (openQuantity > 0) '$openQuantity in open orders',
          ].join(' · '),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildBadge(String text, AppColorTheme theme) {
    return MarketTagBadge(
      tag: text,
      backgroundColor: theme.light,
      textColor: theme.dark,
    );
  }

  Widget _buildActions() {
    return Wrap(
      spacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: _isRemoving ? null : widget.onEdit,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Edit'),
          style: OutlinedButton.styleFrom(foregroundColor: _theme.dark),
        ),
        OutlinedButton.icon(
          onPressed: _isRemoving ? null : _handleRemove,
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('Remove'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.errorRedDark,
          ),
        ),
      ],
    );
  }
}
