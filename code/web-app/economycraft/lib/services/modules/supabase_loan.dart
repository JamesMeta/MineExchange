import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/services/modules/supabase_player.dart';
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

  Future<double?> calculateMaxWeeklyPayment() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      final results = await Future.wait<dynamic>([
        SupabaseHelper.player.calculateUsersAvgWeeklyIncome(),
        _client
            .from("economy_metrics")
            .select('inflation, interest_rate')
            .order('created_at', ascending: false) // Sort newest first
            .limit(1) // Restrict to 1 row
            .maybeSingle(),
      ]);
      final averageWeeklyIncome = results[0] as double?;
      final response = results[1] as Map<String, dynamic>?;

      if (response == null || averageWeeklyIncome == null) {
        return null;
      }

      final double inflation = response["inflation"];

      final safeWeeklySurplus = averageWeeklyIncome * (1 - inflation);
      final maximumSafePayment = safeWeeklySurplus * 0.5;

      return maximumSafePayment;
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

  Future<bool?> createLoan(
    double principal,
    int durationWeeks,
    bool fixedRate,
    bool autoPay,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();

      final metrics = await SupabaseHelper.loan.getEconomyMetrics();

      final interestRate =
          fixedRate
              ? (metrics?.interestRate ?? 0.0) + 0.02
              : (metrics?.interestRate ?? 0.0);

      final oneWeekFromNow = DateTime.now().add(const Duration(days: 7));

      final response =
          await _client.from("loans").insert({
            "user_id": userRowId,
            "principal": principal,
            "starting_principal": principal,
            "remaining_installments": durationWeeks,
            "current_interest_rate": interestRate,
            "next_payment_due": oneWeekFromNow.toIso8601String(),
            "fixed_rate": fixedRate,
            "auto_pay": autoPay,
            "current_payment_amount": 0.0, // Initialize with 0
            "total_paid": 0.0, // Initialize with 0
          }).select();

      if (response == null || response.isEmpty) {
        return false;
      }
      return true;
    } catch (e) {
      developer.log('Error creating loan: $e');
      return null;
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

  Future<bool?> bailoutCitizenLoan(Loan loan, double amount) async {
    try {
      final userBalance = await SupabaseHelper.player.getUserBalance();

      if (userBalance < amount) {
        return false;
      }

      final updatedUserBalance = userBalance - amount;

      final response = await SupabaseHelper.player.updatePlayerBalance(
        updatedUserBalance,
      );

      if (response == true) {
        if (amount >= loan.estimatedMissedAmount) {
          await SupabaseHelper.loan.resetLoanMissedPayments(loan);
        }
        final principalResponse = await SupabaseHelper.loan
            .decreaseLoanPrincipal(loan, amount);

        if (principalResponse != true) {
          await SupabaseHelper.player.updatePlayerBalance(userBalance);
          return false;
        }

        return true;
      }

      return false;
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

  /// Records a `citizen_debt_reduced` policy event for [companyId]: the
  /// owner paid towards a citizen's loan, or took it over. Stores the loan's
  /// principal before and after.
  Future<bool?> insertCitizenDebtReducedEvent({
    required int companyId,
    required double principalBefore,
    required double principalAfter,
  }) async {
    try {
      final response =
          await _client
              .from("colony_policy_events")
              .insert(
                ColonyPolicyEvent.toInsertMap(
                  companyId: companyId,
                  eventType: PolicyEventType.citizenDebtReduced,
                  oldValue: principalBefore,
                  newValue: principalAfter,
                ),
              )
              .select("id")
              .maybeSingle();

      return response != null;
    } catch (e) {
      developer.log('Error inserting citizen debt reduced event: $e');
      return null;
    }
  }
}
