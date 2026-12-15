import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/order_status.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Actions a player can take on an order from its card.
enum OrderAction { deliver, receive, cancel }

/// Buttons and hints at the bottom of an order card. Which ones appear
/// depends on the player's [role] and the order's [status]:
/// - Awaiting delivery: sellers can deliver, both sides can cancel.
/// - Delivered: buyers can mark it received; cancelling is locked.
/// - Received: the order is finished.
class OrderCardActions extends StatelessWidget {
  final OrderRole role;
  final OrderStatus status;

  /// Whether the seller holds enough items to deliver.
  final bool canDeliver;

  /// The action currently running, if any. Disables every button.
  final OrderAction? busyAction;
  final VoidCallback onDeliver;
  final VoidCallback onReceive;
  final VoidCallback onCancel;

  const OrderCardActions({
    super.key,
    required this.role,
    required this.status,
    required this.canDeliver,
    required this.busyAction,
    required this.onDeliver,
    required this.onReceive,
    required this.onCancel,
  });

  bool get _isBusy => busyAction != null;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      OrderStatus.processing || OrderStatus.overdue => _buildAwaitingDelivery(),
      OrderStatus.delivered => _buildDelivered(),
      OrderStatus.received => _buildHint(
        icon: Icons.task_alt,
        message:
            role == OrderRole.buyer
                ? 'Completed: you confirmed you received these items.'
                : 'Completed: the buyer confirmed they received the items.',
        color: AppColors.emeraldGreenDark,
      ),
    };
  }

  Widget _buildAwaitingDelivery() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (role == OrderRole.seller)
          _buildFilledButton(
            action: OrderAction.deliver,
            label: 'Deliver',
            icon: Icons.local_shipping,
            color: AppColors.emeraldGreenDark,
            onPressed: canDeliver ? onDeliver : null,
          )
        else
          _buildHint(
            icon: Icons.schedule,
            message: 'Waiting for the seller to deliver.',
            color: AppColors.textSecondary,
          ),
        _buildCancelButton(),
      ],
    );
  }

  Widget _buildDelivered() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (role == OrderRole.buyer)
          _buildFilledButton(
            action: OrderAction.receive,
            label: 'Mark as received',
            icon: Icons.inventory,
            color: AppColors.diamondBlueDark,
            onPressed: onReceive,
          )
        else
          _buildHint(
            icon: Icons.schedule,
            message: 'Delivered: waiting for the buyer to confirm.',
            color: AppColors.textSecondary,
          ),
        _buildHint(
          icon: Icons.lock_outline,
          message: 'Items delivered, this order can no longer be cancelled.',
          color: AppColors.textMuted,
        ),
      ],
    );
  }

  Widget _buildFilledButton({
    required OrderAction action,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return FilledButton.icon(
      onPressed: _isBusy ? null : onPressed,
      icon: _buildButtonIcon(action, icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildCancelButton() {
    return OutlinedButton.icon(
      onPressed: _isBusy ? null : onCancel,
      icon: _buildButtonIcon(OrderAction.cancel, Icons.close),
      label: const Text('Cancel order'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.errorRedDark,
        side: const BorderSide(color: AppColors.errorRedSoft),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// Swaps the button icon for a spinner while that action is running.
  Widget _buildButtonIcon(OrderAction action, IconData icon) {
    if (busyAction != action) return Icon(icon, size: 18);
    return const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }

  Widget _buildHint({
    required IconData icon,
    required String message,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(message, style: TextStyle(fontSize: 12, color: color)),
        ),
      ],
    );
  }
}
