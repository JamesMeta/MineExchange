/// How an attempt to deliver an order ended.
enum OrderDeliveryResult {
  delivered,

  /// The seller doesn't hold enough of the item.
  notEnoughItems,

  /// The order was already delivered or has been cancelled.
  orderClosed,

  /// Nothing was delivered.
  failed,

  /// The reply was lost, so the order may or may not have been delivered.
  unconfirmed,
}
