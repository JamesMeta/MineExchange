import 'package:economycraft/classes/modals/order.dart';

/// Lifecycle status of an [Order], matching the wording used on the order screens.
enum OrderStatus {
  processing('Processing'),
  overdue('Overdue'),
  delivered('Delivered'),
  received('Received');

  const OrderStatus(this.label);

  final String label;

  /// Whether the order still needs action from the buyer or seller.
  bool get isActive => this != OrderStatus.received;

  static OrderStatus fromOrder(Order order, {DateTime? now}) {
    if (order.received) return OrderStatus.received;
    if (order.complete) return OrderStatus.delivered;
    if (order.orderTimeout.isBefore(now ?? DateTime.now())) {
      return OrderStatus.overdue;
    }
    return OrderStatus.processing;
  }
}
