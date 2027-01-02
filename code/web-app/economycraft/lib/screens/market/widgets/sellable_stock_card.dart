import 'package:economycraft/classes/sellable_stock.dart';
import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// How many of the selected item the player can put on a new sell listing.
class SellableStockCard extends StatelessWidget {
  /// Null while loading, or if loading failed.
  final SellableStock? stock;
  final bool hasError;
  final VoidCallback onRetry;

  const SellableStockCard({
    super.key,
    required this.stock,
    required this.hasError,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (hasError) {
      return LoadErrorMessage(
        message: 'Could not check how many you can sell.',
        onRetry: onRetry,
      );
    }

    final stock = this.stock;
    final theme =
        stock == null || stock.available > 0
            ? AppColorThemes.diamond
            : AppColorThemes.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.light,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.primary),
      ),
      child: Row(
        children: [
          Icon(Icons.inventory_2_outlined, size: 20, color: theme.dark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              stock == null ? 'Checking your inventory…' : '${stock.summary}.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
