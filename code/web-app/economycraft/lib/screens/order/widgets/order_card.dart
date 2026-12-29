import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_inventory_lookup.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/order_status.dart';
import 'package:economycraft/screens/order/widgets/order_card_actions.dart';
import 'package:economycraft/screens/order/widgets/order_inventory_note.dart';
import 'package:economycraft/screens/order/widgets/order_item_image.dart';
import 'package:economycraft/screens/order/widgets/order_status_badge.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One order in the orders list: summary, inventory check and actions.
/// Tapping the card opens the full order details.
class OrderCard extends StatefulWidget {
  final Order order;
  final OrderRole role;
  final Future<List<InventoryItem>?> inventoryFuture;
  final Future<void> Function(Order order) onDeliver;
  final Future<void> Function(Order order) onReceive;
  final Future<void> Function(Order order) onCancel;
  final void Function(Order order) onViewDetails;

  const OrderCard({
    super.key,
    required this.order,
    required this.role,
    required this.inventoryFuture,
    required this.onDeliver,
    required this.onReceive,
    required this.onCancel,
    required this.onViewDetails,
  });

  @override
  State<OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<OrderCard> {
  OrderAction? _busyAction;

  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat('MMM d, h:mm a');

  /// Runs [handler] for this order, showing a spinner on [action]'s button.
  Future<void> _runAction(
    OrderAction action,
    Future<void> Function(Order order) handler,
  ) async {
    setState(() => _busyAction = action);
    await handler(widget.order);
    if (!mounted) return;
    setState(() => _busyAction = null);
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final status = OrderStatus.fromOrder(order);

    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => widget.onViewDetails(order),
        borderRadius: BorderRadius.circular(14),
        hoverColor: AppColors.diamondBlueLight,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadowLight,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(status),
              const SizedBox(height: 10),
              _buildDetailsRow(status),
              const SizedBox(height: 12),
              _buildInventoryAndActions(status),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(OrderStatus status) {
    final order = widget.order;
    final product = order.product;

    return Row(
      children: [
        OrderItemImage(imageUrl: product?.marketItem.avatarUrl),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${order.quantity}× ${product?.name ?? 'Order #${order.id}'}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                _subtitle(),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        OrderStatusBadge(status: status, role: widget.role),
      ],
    );
  }

  String _subtitle() {
    final order = widget.order;
    final itemName = order.product?.marketItem.name;
    final counterpart = _counterpartLabel();
    final parts = [
      'Order #${order.id}',
      if (itemName != null) itemName,
      if (counterpart != null) counterpart,
    ];
    return parts.join(' · ');
  }

  /// "Sold by …" on purchases, "Bought by …" on sales, or null if the
  /// other player's name is unknown.
  String? _counterpartLabel() {
    final order = widget.order;
    final isBuyer = widget.role == OrderRole.buyer;
    final name = isBuyer ? order.seller?.name : order.buyer?.name;
    if (name == null || name.isEmpty) return null;
    return isBuyer ? 'Sold by $name' : 'Bought by $name';
  }

  Widget _buildDetailsRow(OrderStatus status) {
    final order = widget.order;
    final isOverdue = status == OrderStatus.overdue;

    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        if (widget.role == OrderRole.seller)
          _buildDetail(
            icon: Icons.payments_outlined,
            text: '${_currencyFormat.format(order.payment)} earned',
          ),
        if (widget.role == OrderRole.buyer || order.hasTaxes)
          _buildDetail(
            icon:
                widget.role == OrderRole.buyer
                    ? Icons.payments_outlined
                    : Icons.receipt_long_outlined,
            text: _totalPaymentText(),
          ),
        _buildDetail(
          icon: isOverdue ? Icons.warning_amber_rounded : Icons.event,
          text:
              '${isOverdue ? 'Overdue since' : 'Deadline'} '
              '${_dateFormat.format(order.orderTimeout.toLocal())}',
          color: isOverdue ? AppColors.errorRedDark : null,
        ),
      ],
    );
  }

  /// The buyer's total and the taxes in it, for example
  /// "$37.50 paid (incl. $1.50 sales tax + $6.00 tariff)".
  String _totalPaymentText() {
    final order = widget.order;
    final total = _currencyFormat.format(order.totalPayment);
    final paid =
        widget.role == OrderRole.buyer ? '$total paid' : 'Buyer paid $total';
    if (!order.hasTaxes) return paid;

    final taxes = [
      if (order.salesTax > 0)
        '${_currencyFormat.format(order.salesTax)} sales tax',
      if (order.tariffTax > 0)
        '${_currencyFormat.format(order.tariffTax)} tariff',
    ];
    return '$paid (incl. ${taxes.join(' + ')})';
  }

  Widget _buildDetail({
    required IconData icon,
    required String text,
    Color? color,
  }) {
    final foreground = color ?? AppColors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: foreground),
        const SizedBox(width: 4),
        Flexible(
          child: Text(text, style: TextStyle(fontSize: 12, color: foreground)),
        ),
      ],
    );
  }

  /// Inventory note and action buttons both depend on the player's
  /// inventory, so they share one FutureBuilder.
  Widget _buildInventoryAndActions(OrderStatus status) {
    final order = widget.order;

    return FutureBuilder<List<InventoryItem>?>(
      future: widget.inventoryFuture,
      builder: (context, snapshot) {
        final isLoading =
            snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final heldQuantity = snapshot.data?.quantityForOrder(order);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OrderInventoryNote(
              order: order,
              role: widget.role,
              status: status,
              heldQuantity: heldQuantity,
              isLoading: isLoading,
            ),
            OrderCardActions(
              role: widget.role,
              status: status,
              canDeliver: (heldQuantity ?? 0) >= order.quantity,
              busyAction: _busyAction,
              onDeliver:
                  () => _runAction(OrderAction.deliver, widget.onDeliver),
              onReceive:
                  () => _runAction(OrderAction.receive, widget.onReceive),
              onCancel: () => _runAction(OrderAction.cancel, widget.onCancel),
            ),
          ],
        );
      },
    );
  }
}
