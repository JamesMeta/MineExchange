/// Which side of an order the current player is on.
enum OrderRole {
  buyer(label: 'Purchases', queryValue: 'purchases'),
  seller(label: 'Sales', queryValue: 'sales');

  const OrderRole({required this.label, required this.queryValue});

  /// Name shown on the orders screen switch.
  final String label;

  /// Value used in the `/home/orders?view=` query parameter.
  final String queryValue;

  /// Parses the `view` query parameter, defaulting to [OrderRole.buyer].
  static OrderRole fromQueryValue(String? value) {
    return OrderRole.values.firstWhere(
      (role) => role.queryValue == value,
      orElse: () => OrderRole.buyer,
    );
  }
}
