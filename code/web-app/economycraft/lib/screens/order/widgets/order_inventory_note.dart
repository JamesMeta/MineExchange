import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/order_status.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Compares the player's inventory against an order:
/// - Sellers see whether they hold enough items to deliver.
/// - Buyers of a delivered order see how many of the item they now hold.
/// Renders nothing when inventory is not relevant to the order's state.
class OrderInventoryNote extends StatelessWidget {
  final Order order;
  final OrderRole role;
  final OrderStatus status;

  /// Quantity of the order's item in the player's inventory, or null if the
  /// inventory could not be loaded.
  final int? heldQuantity;
  final bool isLoading;

  const OrderInventoryNote({
    super.key,
    required this.order,
    required this.role,
    required this.status,
    required this.heldQuantity,
    required this.isLoading,
  });

  bool get _isAwaitingDelivery =>
      status == OrderStatus.processing || status == OrderStatus.overdue;

  @override
  Widget build(BuildContext context) {
    final isRelevant =
        (role == OrderRole.seller && _isAwaitingDelivery) ||
        (role == OrderRole.buyer && status == OrderStatus.delivered);
    if (!isRelevant) return const SizedBox.shrink();

    if (isLoading) {
      return _buildNote(
        icon: Icons.hourglass_empty,
        message: 'Checking your inventory...',
        theme: null,
      );
    }

    final held = heldQuantity;
    if (held == null) {
      return _buildNote(
        icon: Icons.error_outline,
        message: 'Could not check your inventory.',
        theme: AppColorThemes.error,
      );
    }

    return role == OrderRole.seller
        ? _buildSellerNote(held)
        : _buildBuyerNote(held);
  }

  Widget _buildSellerNote(int held) {
    final hasEnough = held >= order.quantity;
    return _buildNote(
      icon: hasEnough ? Icons.check_circle_outline : Icons.inventory_2_outlined,
      message:
          hasEnough
              ? 'You have $held in your inventory: ready to deliver.'
              : 'You have $held of the ${order.quantity} needed. '
                  'Deposit more of this item to deliver.',
      theme: hasEnough ? AppColorThemes.emerald : AppColorThemes.error,
    );
  }

  Widget _buildBuyerNote(int held) {
    // Holding fewer than ordered most likely means the buyer already
    // withdrew some in game, not that the delivery went wrong.
    final message =
        held >= order.quantity
            ? 'You currently hold $held of this item in your inventory.'
            : 'You currently hold $held of this item. That is fewer than the '
                '${order.quantity} ordered, so you have probably already '
                'withdrawn some.';

    return _buildNote(
      icon: Icons.inventory_2_outlined,
      message: message,
      theme: AppColorThemes.diamond,
    );
  }

  Widget _buildNote({
    required IconData icon,
    required String message,
    required AppColorTheme? theme,
  }) {
    final foreground = theme?.dark ?? AppColors.textSecondary;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme?.light ?? AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
