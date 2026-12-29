import 'package:economycraft/classes/blockhut.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One blockhut in the Buildings grid: its picture, name and price, plus how
/// many the owner already holds.
class BlockhutGridTile extends StatelessWidget {
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  final Blockhut blockhut;
  final int ownedQuantity;
  final VoidCallback onTap;

  const BlockhutGridTile({
    super.key,
    required this.blockhut,
    required this.ownedQuantity,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.emeraldGreenMint,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  MarketProductAvatar(
                    imageUrl: blockhut.avatarUrl,
                    backgroundColor: AppColors.surfaceLight,
                    size: 88,
                    showLoadingSpinner: false,
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: _buildName()),
                  const SizedBox(height: 8),
                  _buildPriceChip(),
                ],
              ),
            ),
            if (ownedQuantity > 0)
              Positioned(top: 8, right: 8, child: _buildOwnedBadge()),
          ],
        ),
      ),
    );
  }

  Widget _buildName() {
    return Text(
      blockhut.name,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildPriceChip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.emeraldGreenLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.emeraldGreenBorder),
      ),
      child: Text(
        _currencyFormat.format(blockhut.price),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppColors.emeraldGreenDark,
        ),
      ),
    );
  }

  /// Tells the owner they already have some of this hut in their inventory.
  Widget _buildOwnedBadge() {
    return Tooltip(
      message: 'In your inventory',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.diamondBlueLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.diamondBlueDark),
        ),
        child: Text(
          'x$ownedQuantity',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.diamondBlueDark,
          ),
        ),
      ),
    );
  }
}
