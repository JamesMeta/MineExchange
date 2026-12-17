import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/order_status.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Colored pill showing an order's [OrderStatus].
class OrderStatusBadge extends StatelessWidget {
  final OrderStatus status;
  final OrderRole role;

  const OrderStatusBadge({super.key, required this.status, required this.role});

  /// Same mapping as the home screen summary: an overdue order is the
  /// seller's problem, so buyers get the softer error theme.
  static AppColorTheme colorThemeFor(OrderStatus status, OrderRole role) {
    return switch (status) {
      OrderStatus.processing => AppColorThemes.warning,
      OrderStatus.overdue =>
        role == OrderRole.seller
            ? AppColorThemes.error
            : AppColorThemes.errorSoft,
      OrderStatus.delivered => AppColorThemes.diamond,
      OrderStatus.received => AppColorThemes.emerald,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = colorThemeFor(status, role);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.light,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.primary.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: theme.dark,
        ),
      ),
    );
  }
}
