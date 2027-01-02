/// How an attempt to order from a listing ended.
enum OrderPlacementResult {
  placed,

  /// The listing's price is no longer the one the player was shown.
  priceChanged,

  /// Nothing was ordered or charged.
  failed,

  /// The reply was lost, so the order may or may not have been placed.
  unconfirmed,
}
