/// Snapshot of how far a user has gotten through account setup.
///
/// Cached in browser storage so a page refresh resumes where the user left
/// off instead of repeating steps that already wrote to the database.
class AccountSetupProgress {
  final int pageIndex;
  final bool hasPlayedBefore;

  /// Key into `startingLoans` chosen on the loan page.
  final String? selectedLoanKey;

  // Final page tasks that already succeeded, so a resume never repeats them.
  final bool hasCreatedLoan;
  final bool hasAddedStartingItems;

  const AccountSetupProgress({
    this.pageIndex = 0,
    this.hasPlayedBefore = false,
    this.selectedLoanKey,
    this.hasCreatedLoan = false,
    this.hasAddedStartingItems = false,
  });

  factory AccountSetupProgress.fromJson(Map<String, dynamic> json) {
    return AccountSetupProgress(
      pageIndex: json['pageIndex'] as int? ?? 0,
      hasPlayedBefore: json['hasPlayedBefore'] as bool? ?? false,
      selectedLoanKey: json['selectedLoanKey'] as String?,
      hasCreatedLoan: json['hasCreatedLoan'] as bool? ?? false,
      hasAddedStartingItems: json['hasAddedStartingItems'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pageIndex': pageIndex,
      'hasPlayedBefore': hasPlayedBefore,
      'selectedLoanKey': selectedLoanKey,
      'hasCreatedLoan': hasCreatedLoan,
      'hasAddedStartingItems': hasAddedStartingItems,
    };
  }

  AccountSetupProgress copyWith({
    int? pageIndex,
    bool? hasPlayedBefore,
    String? selectedLoanKey,
    bool? hasCreatedLoan,
    bool? hasAddedStartingItems,
  }) {
    return AccountSetupProgress(
      pageIndex: pageIndex ?? this.pageIndex,
      hasPlayedBefore: hasPlayedBefore ?? this.hasPlayedBefore,
      selectedLoanKey: selectedLoanKey ?? this.selectedLoanKey,
      hasCreatedLoan: hasCreatedLoan ?? this.hasCreatedLoan,
      hasAddedStartingItems:
          hasAddedStartingItems ?? this.hasAddedStartingItems,
    );
  }
}
