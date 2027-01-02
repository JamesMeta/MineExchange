import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/classes/modals/product.dart';

class ColonyCitizen {
  final Player player;
  final List<Loan> loans;
  final List<Product> products;

  ColonyCitizen({
    required this.player,
    required this.loans,
    required this.products,
  });

  /// Loans that still have principal left to pay.
  List<Loan> get activeLoans =>
      loans.where((loan) => loan.currentPrincipal > 0).toList();

  /// Principal still owed across all of the citizen's loans.
  double get totalDebt =>
      activeLoans.fold(0, (total, loan) => total + loan.currentPrincipal);

  /// Missed payments across all of the citizen's active loans.
  int get missedPayments =>
      activeLoans.fold(0, (total, loan) => total + loan.missedPayments);

  bool get isBehindOnPayments => missedPayments > 0;

  /// The earliest upcoming payment date across active loans, or null if the
  /// citizen has no active loans.
  DateTime? get nextPaymentDue {
    final dueDates =
        activeLoans
            .map((loan) => DateTime.tryParse(loan.nextPaymentDue))
            .whereType<DateTime>()
            .toList()
          ..sort();
    return dueDates.isEmpty ? null : dueDates.first;
  }

  /// Listings the citizen currently has on the market. Sold-out ones are left
  /// out.
  List<Product> get activeListings =>
      products.where((product) => !product.isSoldOut).toList();
}
