/// How an attempt to order from a listing ended.
enum OrderPlacementResult {
  placed,

  /// The player posted the listing themselves.
  ownListing,

  /// The listing's owner has removed it.
  listingRemoved,

  /// The listing's price is no longer the one the player was shown.
  priceChanged,

  /// The listing has fewer items left than were ordered.
  notEnoughLeft,

  /// The player is selling more than they have left after the sales they
  /// still have to deliver.
  notEnoughItems,

  /// The buyer can't pay for the order. On a buy listing that is its owner.
  insufficientFunds,

  /// Nothing was ordered or charged.
  failed,

  /// The reply was lost, so the order may or may not have been placed.
  unconfirmed;

  /// Whether what the player was shown may no longer be right.
  bool get needsReload => this != placed && this != failed;

  /// Whether ordering again with the same details can't work or isn't safe.
  bool get blocksRetry => needsReload && this != insufficientFunds;
}
