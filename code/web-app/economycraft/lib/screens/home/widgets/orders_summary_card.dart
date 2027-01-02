import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/order_status.dart';
import 'package:economycraft/classes/orders_needing_attention.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Block summarising a list of orders by status, followed by the most urgent
/// orders that still need attention. Used for both purchases and sales.
class OrdersSummaryCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final AppColorTheme colorTheme;
  final Future<List<Order>?> ordersFuture;

  /// Whether these are the player's purchases or sales.
  final OrderRole role;
  final String emptyMessage;
  final VoidCallback onRetry;
  final VoidCallback onViewAll;
  final ValueChanged<Order> onViewOrder;

  /// Theme for the overdue tag. Sellers see the strong error theme because an
  /// overdue order is on them; buyers get a softer one since it's informational.
  final AppColorTheme overdueColorTheme;

  const OrdersSummaryCard({
    super.key,
    required this.title,
    required this.icon,
    required this.ordersFuture,
    required this.role,
    required this.emptyMessage,
    required this.onRetry,
    required this.onViewAll,
    required this.onViewOrder,
    this.colorTheme = AppColorThemes.diamond,
    this.overdueColorTheme = AppColorThemes.error,
  });

  static const int _maxUrgentOrders = 4;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: title,
      icon: icon,
      colorTheme: colorTheme,
      actionLabel: 'View all',
      onActionPressed: onViewAll,
      child: FutureContent<List<Order>>(
        future: ordersFuture,
        skeleton: const DashboardLoadingPlaceholder(height: 160),
        error: LoadErrorMessage(
          message: 'Could not load these orders.',
          onRetry: onRetry,
        ),
        builder: (context, orders) => _buildContent(orders),
      ),
    );
  }

  Widget _buildContent(List<Order> orders) {
    if (orders.isEmpty) {
      return DashboardEmptyState(
        icon: Icons.inbox_outlined,
        message: emptyMessage,
      );
    }

    final statusCounts = _countByStatus(orders);
    final urgentOrders =
        orders.needingAttention(role).take(_maxUrgentOrders).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              OrderStatus.values
                  .map(
                    (status) => _OrderStatusCountChip(
                      status: status,
                      statusTheme: _colorThemeForStatus(status),
                      count: statusCounts[status] ?? 0,
                    ),
                  )
                  .toList(),
        ),
        const SizedBox(height: 12),
        if (urgentOrders.isEmpty)
          DashboardEmptyState(
            icon: Icons.check_circle_outline,
            message:
                role == OrderRole.buyer
                    ? 'All caught up — no open orders.'
                    : 'All caught up — nothing to deliver.',
          )
        else
          ...urgentOrders.map((order) {
            final status = OrderStatus.fromOrder(order);
            return _OrderRow(
              order: order,
              role: role,
              status: status,
              statusTheme: _colorThemeForStatus(status),
              onTap: () => onViewOrder(order),
            );
          }),
      ],
    );
  }

  Map<OrderStatus, int> _countByStatus(List<Order> orders) {
    final counts = <OrderStatus, int>{};
    for (final order in orders) {
      final status = OrderStatus.fromOrder(order);
      counts[status] = (counts[status] ?? 0) + 1;
    }
    return counts;
  }

  /// Shared color mapping so chips and rows agree on what each status looks like.
  AppColorTheme _colorThemeForStatus(OrderStatus status) {
    return switch (status) {
      OrderStatus.processing => AppColorThemes.warning,
      OrderStatus.overdue => overdueColorTheme,
      OrderStatus.delivered => AppColorThemes.diamond,
      OrderStatus.received => AppColorThemes.emerald,
    };
  }
}

class _OrderStatusCountChip extends StatelessWidget {
  final OrderStatus status;
  final AppColorTheme statusTheme;
  final int count;

  const _OrderStatusCountChip({
    required this.status,
    required this.statusTheme,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final theme = statusTheme;
    final isZero = count == 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isZero ? AppColors.surfaceMuted : theme.light,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count ${status.label}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isZero ? AppColors.textMuted : theme.dark,
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final Order order;
  final OrderRole role;
  final OrderStatus status;
  final AppColorTheme statusTheme;
  final VoidCallback onTap;

  const _OrderRow({
    required this.order,
    required this.role,
    required this.status,
    required this.statusTheme,
    required this.onTap,
  });

  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat('MMM d');

  /// Buyers see their total with taxes, sellers what they were paid.
  String get _amountText {
    return role == OrderRole.buyer
        ? '${_currencyFormat.format(order.totalPayment)} paid'
        : '${_currencyFormat.format(order.payment)} earned';
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(10);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: _buildContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final theme = statusTheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${order.quantity}× ${order.marketItem.name}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '$_amountText'
                ' · due ${_dateFormat.format(order.orderTimeout.toLocal())}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.light,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            status.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.dark,
            ),
          ),
        ),
      ],
    );
  }
}
