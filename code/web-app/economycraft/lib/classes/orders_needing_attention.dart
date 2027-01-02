import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/order_status.dart';

extension OrdersNeedingAttention on Iterable<Order> {
  /// The open orders that matter to [role], most urgent first: overdue orders,
  /// then the rest, each by deadline.
  ///
  /// Sellers are done with an order once it is delivered. Buyers still have to
  /// mark it as received.
  List<Order> needingAttention(OrderRole role, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    OrderStatus statusOf(Order order) =>
        OrderStatus.fromOrder(order, now: currentTime);

    bool needsAttention(Order order) {
      final status = statusOf(order);
      if (role == OrderRole.seller && status == OrderStatus.delivered) {
        return false;
      }
      return status.isActive;
    }

    int compareUrgency(Order a, Order b) {
      final isOverdue = statusOf(a) == OrderStatus.overdue;
      if (isOverdue != (statusOf(b) == OrderStatus.overdue)) {
        return isOverdue ? -1 : 1;
      }
      return a.orderTimeout.compareTo(b.orderTimeout);
    }

    return where(needsAttention).toList()..sort(compareUrgency);
  }
}
