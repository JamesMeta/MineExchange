/// How an attempt to edit a listing ended.
enum ListingUpdateResult {
  saved,

  /// Someone ordered from the listing, or it was changed or removed, since the
  /// player opened it. Nothing was saved.
  listingChanged,

  failed,
}
