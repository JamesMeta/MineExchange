import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/services/supabase_helper.dart';

/// Loads everything the Economy tab shows. Each method resolves to null when
/// its data could not be loaded.
///
/// `sinceDay` is a calendar day from [EconomyRange.startDay]; null loads
/// everything.
class ColonyEconomyLoader {
  const ColonyEconomyLoader();

  /// The colony's daily figures, oldest first.
  Future<List<ColonyHistoryEntry>?> fetchHistory(
    int colonyId, {
    DateTime? sinceDay,
  }) {
    return SupabaseHelper.company.getColonyHistory(
      colonyId,
      since: _startOf(sinceDay),
    );
  }

  /// What the colony traded per day, item and partner, oldest first.
  Future<List<ColonyTradeEntry>?> fetchTrade(
    int colonyId, {
    DateTime? sinceDay,
  }) {
    return SupabaseHelper.company.getColonyTrade(colonyId, sinceDay: sinceDay);
  }

  /// Campaigns that ran at any time in the range, ended ones included.
  Future<List<AdCampaign>?> fetchCampaigns(int colonyId, {DateTime? sinceDay}) {
    return SupabaseHelper.company.fetchAdCampaignsInRange(
      colonyId,
      since: _startOf(sinceDay),
    );
  }

  /// Every policy change in the range, oldest first.
  Future<List<ColonyPolicyEvent>?> fetchPolicyEvents(
    int colonyId, {
    DateTime? sinceDay,
  }) {
    return SupabaseHelper.company.fetchPolicyEventsInRange(
      colonyId,
      since: _startOf(sinceDay),
    );
  }

  /// Reputation changes in the range, newest first.
  Future<List<ReputationEvent>?> fetchReputation(
    int colonyId, {
    DateTime? sinceDay,
  }) {
    return SupabaseHelper.company.getColonyReputationHistory(
      colonyId,
      since: _startOf(sinceDay),
    );
  }

  /// The colony's citizens with their loans.
  Future<List<ColonyCitizen>?> fetchCitizens(int colonyId) {
    return SupabaseHelper.company.getColonyCitizens(colonyId);
  }

  /// The signed-in owner's own loans, wherever they hold citizenship.
  Future<List<Loan>?> fetchOwnerLoans() {
    return SupabaseHelper.loan.getUsersLoans();
  }

  /// When [day] began in UTC, for columns that hold a timestamp.
  DateTime? _startOf(DateTime? day) {
    return day == null ? null : economyDayStartUtc(day);
  }
}
