import 'package:economycraft/classes/account_setup_progress.dart';
import 'package:economycraft/classes/starting_loan_option.dart';

/// Page order of account setup.
abstract final class AccountSetupPage {
  static const int welcome = 0;
  static const int rules = 1;
  static const int profile = 2;
  static const int colony = 3;
  static const int loan = 4;
  static const int finalizing = 5;
}

/// The account setup steps the database says are already done.
class AccountSetupStatus {
  final bool isComplete;
  final bool hasUsername;
  final bool hasColony;

  /// What the player's starting loan was for, or null if they have none.
  final double? startingLoanPrincipal;

  const AccountSetupStatus({
    required this.isComplete,
    required this.hasUsername,
    required this.hasColony,
    required this.startingLoanPrincipal,
  });

  /// Where setup should continue: the first step that isn't done. [saved] only
  /// decides what the database can't tell, such as the "no loan" choice.
  AccountSetupProgress resume(
    AccountSetupProgress saved,
    List<StartingLoanOption> loanOptions,
  ) {
    if (!hasUsername) {
      return saved.copyWith(
        pageIndex: saved.pageIndex.clamp(
          AccountSetupPage.welcome,
          AccountSetupPage.profile,
        ),
      );
    }
    if (!hasColony) return saved.copyWith(pageIndex: AccountSetupPage.colony);

    for (final option in loanOptions) {
      if (!option.isNoLoan && option.principal == startingLoanPrincipal) {
        return saved.copyWith(
          pageIndex: AccountSetupPage.finalizing,
          selectedLoanKey: option.key,
        );
      }
    }

    final hasChosenLoan =
        saved.pageIndex >= AccountSetupPage.finalizing &&
        loanOptions.any((option) => option.key == saved.selectedLoanKey);
    return saved.copyWith(
      pageIndex:
          hasChosenLoan ? AccountSetupPage.finalizing : AccountSetupPage.loan,
    );
  }
}
