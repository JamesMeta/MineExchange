/// Snapshot of how far a user has gotten through account setup.
///
/// Cached in browser storage so a page refresh resumes where the user left
/// off. It only holds choices: which steps already wrote to the database is
/// read from there, see `AccountSetupStatus`.
class AccountSetupProgress {
  final int pageIndex;
  final bool hasPlayedBefore;

  /// Key into `startingLoans` chosen on the loan page.
  final String? selectedLoanKey;

  const AccountSetupProgress({
    this.pageIndex = 0,
    this.hasPlayedBefore = false,
    this.selectedLoanKey,
  });

  factory AccountSetupProgress.fromJson(Map<String, dynamic> json) {
    return AccountSetupProgress(
      pageIndex: json['pageIndex'] as int? ?? 0,
      hasPlayedBefore: json['hasPlayedBefore'] as bool? ?? false,
      selectedLoanKey: json['selectedLoanKey'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pageIndex': pageIndex,
      'hasPlayedBefore': hasPlayedBefore,
      'selectedLoanKey': selectedLoanKey,
    };
  }

  AccountSetupProgress copyWith({
    int? pageIndex,
    bool? hasPlayedBefore,
    String? selectedLoanKey,
  }) {
    return AccountSetupProgress(
      pageIndex: pageIndex ?? this.pageIndex,
      hasPlayedBefore: hasPlayedBefore ?? this.hasPlayedBefore,
      selectedLoanKey: selectedLoanKey ?? this.selectedLoanKey,
    );
  }
}
