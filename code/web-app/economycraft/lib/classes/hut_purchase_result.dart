/// How an attempt to buy a building hut ended.
enum HutPurchaseResult {
  purchased,
  insufficientFunds,

  /// The price is no longer the one the player was shown.
  priceChanged,

  /// Nothing was bought or charged.
  failed,

  /// The reply was lost, so the purchase may or may not have gone through.
  unconfirmed,
}
