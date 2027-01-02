/// How an attempt to take out a loan ended.
enum LoanCreationResult {
  created,

  /// The weekly payment is more than the player can still take on.
  overLimit,

  /// There is no current interest rate to lend at.
  rateUnavailable,

  /// No loan was created.
  failed,

  /// The reply was lost, so the loan may or may not have been created.
  unconfirmed,
}
