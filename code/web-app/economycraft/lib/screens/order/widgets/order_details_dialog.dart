import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/order_status.dart';
import 'package:economycraft/screens/order/widgets/order_item_image.dart';
import 'package:economycraft/screens/order/widgets/order_status_badge.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Read-only view of every detail of an order.
class OrderDetailsDialog extends StatelessWidget {
  final Order order;
  final OrderRole role;

  const OrderDetailsDialog({
    super.key,
    required this.order,
    required this.role,
  });

  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat('MMM d, yyyy · h:mm a');

  @override
  Widget build(BuildContext context) {
    final status = OrderStatus.fromOrder(order);

    return AlertDialog(
      backgroundColor: AppColors.surfaceWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      title: _buildTitle(status),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(child: _buildDetails(status)),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.diamondBlueDark,
          ),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _buildTitle(OrderStatus status) {
    return Row(
      children: [
        OrderItemImage(imageUrl: order.marketItem.avatarUrl, size: 56),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.marketItem.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              OrderStatusBadge(status: status, role: role),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetails(OrderStatus status) {
    final marketItem = order.marketItem;
    final listingTitle = order.listingTitle;
    final description = order.product?.description ?? '';
    final sellerName = order.seller?.name;
    final buyerName = order.buyer?.name;
    final unitPrice = order.quantity > 0 ? order.payment / order.quantity : 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DetailRow(label: 'Order ID', value: '#${order.id}'),
        _DetailRow(
          label: 'You are the',
          value: role == OrderRole.buyer ? 'Buyer' : 'Seller',
        ),
        if (role == OrderRole.buyer &&
            sellerName != null &&
            sellerName.isNotEmpty)
          _DetailRow(label: 'Seller', value: sellerName),
        if (role == OrderRole.seller &&
            buyerName != null &&
            buyerName.isNotEmpty)
          _DetailRow(label: 'Buyer', value: buyerName),
        _DetailRow(label: 'Item', value: marketItem.name),
        if (marketItem.minecraftTag.isNotEmpty)
          _DetailRow(label: 'Minecraft tag', value: marketItem.minecraftTag),
        if (listingTitle != null)
          _DetailRow(label: 'Listed as', value: listingTitle),
        _DetailRow(label: 'Quantity', value: '${order.quantity}'),
        _DetailRow(
          label: 'Unit price',
          value: _currencyFormat.format(unitPrice),
        ),
        _DetailRow(
          label: 'Subtotal',
          value: _currencyFormat.format(order.payment),
        ),
        _DetailRow(
          label: 'Sales tax',
          value: _currencyFormat.format(order.salesTax),
        ),
        _DetailRow(
          label: 'Tariff',
          value: _currencyFormat.format(order.tariffTax),
        ),
        _DetailRow(
          label: 'Total payment',
          value: _currencyFormat.format(order.totalPayment),
        ),
        if (role == OrderRole.seller)
          _DetailRow(
            label: 'You earned',
            value: _currencyFormat.format(order.payment),
            valueColor: AppColors.emeraldGreenDark,
          ),
        const Divider(height: 24, color: AppColors.divider),
        _DetailRow(
          label: 'Placed',
          value: _dateFormat.format(order.createdAt.toLocal()),
        ),
        _DetailRow(
          label: 'Deadline',
          value: _dateFormat.format(order.orderTimeout.toLocal()),
          valueColor:
              status == OrderStatus.overdue ? AppColors.errorRedDark : null,
        ),
        _DetailRow(label: 'Delivered', value: order.complete ? 'Yes' : 'No'),
        _DetailRow(label: 'Received', value: order.received ? 'Yes' : 'No'),
        if (description.isNotEmpty) ...[
          const Divider(height: 24, color: AppColors.divider),
          const Text(
            'Listing description',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
        ],
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
