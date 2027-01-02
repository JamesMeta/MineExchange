import 'package:economycraft/classes/loan_creation_result.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/services/modules/supabase_player.dart';
import 'package:economycraft/services/rpc_rejection.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'dart:math';

class SupabaseLoan {
  static final _client = Supabase.instance.client;

  Future<List<Loan>?> getUsersLoans() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;

      final response = await _client
          .from("loans")
          .select()
          .eq("user_id", userRowId);

      return response.map((loanMap) => Loan.fromMap(loanMap)).toList();
    } catch (e) {
      developer.log('Error fetching user loans $e');
      return null;
    }
  }

  /// How many of the current player's unpaid loans have missed payments, or
  /// null if they could not be counted.
  Future<int?> countLoansWithMissedPayments() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;
      return await _client
          .from('loans')
          .count()
          .eq('user_id', userRowId)
          .gt('principal', 0)
          .gt('missed_payments', 0);
    } catch (e) {
      developer.log('Error counting loans with missed payments: $e');
      return null;
    }
  }

  /// What each of these players still owes on loans, by player row id. Players
  /// without unpaid loans are included with 0. Null if it could not be loaded.
  Future<Map<int, double>?> getPlayerDebts(List<int> playerIds) async {
    try {
      final debts = {for (final playerId in playerIds) playerId: 0.0};
      if (debts.isEmpty) return debts;

      final response = await _client
          .from('loans')
          .select('user_id, principal')
          .inFilter('user_id', playerIds)
          // 0 or less means the loan is paid off.
          .gt('principal', 0);

      for (final loan in response) {
        final playerId = loan['user_id'] as int;
        final principal = (loan['principal'] as num).toDouble();
        debts[playerId] = (debts[playerId] ?? 0) + principal;
      }
      return debts;
    } catch (e) {
      developer.log('Error fetching player debts: $e');
      return null;
    }
  }

  Future<bool?> setLoanPaymentForPayPeriod(
    Loan loan,
    double paymentAmount,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      final response =
          await _client
              .from("loans")
              .update({"current_payment_amount": paymentAmount})
              .eq('id', loan.id)
              .select();

      if (response == null || response.isEmpty) {
        return false;
      }
      return true;
    } catch (e) {
      developer.log('Error setting loan payment  $e');
      return null;
    }
  }

  Future<bool?> updateLoanAutopaymentStatus(Loan loan, bool state) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      final response =
          await _client
              .from("loans")
              .update({"auto_pay": state})
              .eq('id', loan.id)
              .select();

      if (response == null || response.isEmpty) {
        return false;
      }
      return true;
    } catch (e) {
      developer.log('Error setting autopayment state  $e');
      return null;
    }
  }

  /// The most the player can afford to pay each week on a new loan, after the
  /// payments on their current loans. Calculated by the same database function
  /// that enforces the limit in [createLoan]. Returns null if it failed.
  Future<double?> calculateMaxWeeklyPayment() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      return await _getMaxWeeklyPaymentRpc();
    } catch (e) {
      developer.log('Error calculating max weekly payment  $e');
      return null;
    }
  }

  Future<({double interestRate, double inflation, double costMultiplier})?>
  getEconomyMetrics() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      final response =
          await _client
              .from("economy_metrics")
              .select('interest_rate, inflation, cost_multiplier')
              .order('created_at', ascending: false) // Sort newest first
              .limit(1) // Restrict to 1 row
              .maybeSingle();

      if (response == null) {
        return null;
      }

      final interestRate = response['interest_rate'];
      final inflation = response['inflation'];
      final costMultiplier = response['cost_multiplier'];
      if (interestRate is! num || inflation is! num || costMultiplier is! num) {
        return null;
      }

      return (
        interestRate: interestRate.toDouble(),
        inflation: inflation.toDouble(),
        costMultiplier: costMultiplier.toDouble(),
      );
    } catch (e) {
      developer.log('Error fetching economy metrics: $e');
      return null;
    }
  }

  /// Takes out a loan and pays the principal into the player's balance, in one
  /// transaction. The database sets the interest rate, and refuses the loan if
  /// there is no current rate or it is over the player's borrowing limit.
  Future<LoanCreationResult> createLoan(
    double principal,
    int durationWeeks,
    bool fixedRate,
    bool autoPay,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return LoanCreationResult.failed;
    }
    try {
      final loanId = await _createLoanRpc(
        principal: principal,
        durationWeeks: durationWeeks,
        fixedRate: fixedRate,
        autoPay: autoPay,
      );
      return loanId == null
          ? LoanCreationResult.failed
          : LoanCreationResult.created;
    } catch (e) {
      developer.log('Error creating loan: $e');
      final rejection = RpcRejection.fromError(e);
      if (!rejection.isConfirmed) return LoanCreationResult.unconfirmed;
      return switch (rejection.reason) {
        'over_limit' => LoanCreationResult.overLimit,
        'rate_unavailable' => LoanCreationResult.rateUnavailable,
        _ => LoanCreationResult.failed,
      };
    }
  }

  /// Moves the loan to the signed-in player. The pledged payment is reset to
  /// 0 so nothing is withdrawn from the new owner until they set one.
  Future<bool?> changeLoanOwnershipToSelf(int loanId) async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;

      final response =
          await _client
              .from("loans")
              .update({'user_id': userRowId, 'current_payment_amount': 0})
              .eq('id', loanId)
              .select('user_id')
              .maybeSingle();

      return response?['user_id'] == userRowId;
    } catch (e) {
      developer.log('Error assuming control of loan: $e');
      return null;
    }
  }

  /// Pays [amount] of a citizen's loan from the signed-in colony owner's
  /// balance, in one transaction. Paying at least the missed amount also clears
  /// the missed payments. Returns null if it failed, with nothing changed.
  Future<bool?> bailoutCitizenLoan(Loan loan, double amount) async {
    try {
      final principalLeft = await _bailOutLoanRpc(
        loanId: loan.id,
        amount: amount,
      );
      return principalLeft != null;
    } catch (e) {
      developer.log('Error bailing out loan: $e');
      return null;
    }
  }

  /// Clears the loan's missed payments. Each cleared payment counts as a
  /// completed one, so remaining installments drop by the same number.
  Future<bool?> resetLoanMissedPayments(Loan loan) async {
    try {
      final remainingInstallments = max(
        0,
        loan.remainingInstallments - loan.missedPayments,
      );

      final response =
          await _client
              .from("loans")
              .update({
                "missed_payments": 0,
                "remaining_installments": remainingInstallments,
              })
              .eq("id", loan.id)
              .select("missed_payments")
              .maybeSingle();

      return response?['missed_payments'] == 0;
    } catch (e) {
      developer.log('Error resetting loan missed payments $e');
      return null;
    }
  }

  Future<bool?> decreaseLoanPrincipal(Loan loan, double amountDelta) async {
    try {
      final newPrincipal = loan.currentPrincipal - amountDelta;

      final totalPaid = loan.totalPaid + amountDelta;

      final response =
          await _client
              .from("loans")
              .update({"principal": newPrincipal, "total_paid": totalPaid})
              .eq("id", loan.id)
              .select("id")
              .maybeSingle();

      return response?['id'] == loan.id;
    } catch (e) {
      developer.log('Error updating loan principal $e');
      return null;
    }
  }

  // ── Database functions (RPC) ───────────────────────────────────────────────

  /// Calls `get_max_weekly_payment` for the signed-in player.
  Future<double?> _getMaxWeeklyPaymentRpc() async {
    final response = await _client.rpc('get_max_weekly_payment');
    return (response as num?)?.toDouble();
  }

  /// Calls `create_loan`. Returns the new loan's id.
  Future<int?> _createLoanRpc({
    required double principal,
    required int durationWeeks,
    required bool fixedRate,
    required bool autoPay,
  }) async {
    final response = await _client.rpc(
      'create_loan',
      params: {
        'p_principal': principal,
        'p_duration_weeks': durationWeeks,
        'p_fixed_rate': fixedRate,
        'p_auto_pay': autoPay,
      },
    );
    return response as int?;
  }

  /// Calls `bail_out_loan`. Returns the principal left on the loan.
  Future<double?> _bailOutLoanRpc({
    required int loanId,
    required double amount,
  }) async {
    // TODO: Run schema/functions/bail_out_loan.sql in Supabase. Until then
    // bailouts fail.
    final response = await _client.rpc(
      'bail_out_loan',
      params: {'p_loan_id': loanId, 'p_amount': amount},
    );
    return (response as num?)?.toDouble();
  }
}
