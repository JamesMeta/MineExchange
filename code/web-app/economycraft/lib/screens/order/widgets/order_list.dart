import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/order_status.dart';
import 'package:economycraft/screens/order/widgets/order_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Orders for one [role]. Open orders are always shown; past (completed)
/// orders are hidden behind a toggle.
class OrderList extends StatefulWidget {
  final OrderRole role;
  final Future<List<Order>> ordersFuture;
  final Future<List<InventoryItem>?> inventoryFuture;
  final Future<void> Function(Order order) onDeliver;
  final Future<void> Function(Order order) onReceive;
  final Future<void> Function(Order order) onCancel;
  final void Function(Order order) onViewDetails;

  const OrderList({
    super.key,
    required this.role,
    required this.ordersFuture,
    required this.inventoryFuture,
    required this.onDeliver,
    required this.onReceive,
    required this.onCancel,
    required this.onViewDetails,
  });

  @override
  State<OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<OrderList> {
  bool _showPastOrders = false;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Order>>(
      future: widget.ordersFuture,
      builder: (context, snapshot) {
        // Keep showing the previous orders while a refresh is loading.
        if (!snapshot.hasData) {
          if (snapshot.hasError) {
            return const _OrdersMessage(
              icon: Icons.error_outline,
              message: 'Could not load your orders.',
              isError: true,
            );
          }
          return const Center(child: CircularProgressIndicator());
        }
        return _buildOrders(snapshot.data!);
      },
    );
  }

  Widget _buildOrders(List<Order> orders) {
    if (orders.isEmpty) {
      return _OrdersMessage(
        icon: Icons.inbox_outlined,
        message:
            widget.role == OrderRole.buyer
                ? 'You have not bought anything yet. Orders you place on the market will show up here.'
                : 'No one has ordered your products yet. Orders for your listings will show up here.',
      );
    }

    final openOrders =
        orders.where((order) => OrderStatus.fromOrder(order).isActive).toList();
    final pastOrders =
        orders
            .where((order) => !OrderStatus.fromOrder(order).isActive)
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        _buildPastOrdersToggle(pastOrders.length),
        _SectionHeader(title: 'Open orders', count: openOrders.length),
        if (openOrders.isEmpty)
          const _OrdersMessage(
            icon: Icons.check_circle_outline,
            message: 'All caught up, no open orders.',
          ),
        ...openOrders.map(_buildCard),
        if (_showPastOrders) ...[
          const SizedBox(height: 12),
          _SectionHeader(title: 'Past orders', count: pastOrders.length),
          if (pastOrders.isEmpty)
            const _OrdersMessage(
              icon: Icons.history,
              message: 'No past orders yet.',
            ),
          ...pastOrders.map(_buildCard),
        ],
      ],
    );
  }

  Widget _buildPastOrdersToggle(int pastOrderCount) {
    return Align(
      alignment: Alignment.centerRight,
      child: FilterChip(
        avatar: Icon(
          Icons.history,
          size: 18,
          color:
              _showPastOrders
                  ? AppColors.diamondBlueDark
                  : AppColors.textSecondary,
        ),
        label: Text('Show past orders ($pastOrderCount)'),
        selected: _showPastOrders,
        showCheckmark: false,
        onSelected: (selected) => setState(() => _showPastOrders = selected),
        backgroundColor: AppColors.surfaceWhite,
        selectedColor: AppColors.diamondBlueSoft,
        side: const BorderSide(color: AppColors.border),
        labelStyle: TextStyle(
          fontSize: 13,
          color:
              _showPastOrders
                  ? AppColors.diamondBlueDark
                  : AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildCard(Order order) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OrderCard(
        key: ValueKey(order.id),
        order: order,
        role: widget.role,
        inventoryFuture: widget.inventoryFuture,
        onDeliver: widget.onDeliver,
        onReceive: widget.onReceive,
        onCancel: widget.onCancel,
        onViewDetails: widget.onViewDetails,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
      child: Text(
        '$title ($count)',
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _OrdersMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final bool isError;

  const _OrdersMessage({
    required this.icon,
    required this.message,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.errorRedDark : AppColors.textSecondary;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: color),
          ),
        ],
      ),
    );
  }
}
