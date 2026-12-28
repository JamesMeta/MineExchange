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
  }) async {
    // TODO: Connect backend - SupabaseHelper.company.getColonyHistory(colonyId, since)
    // Table: company_history
    // Columns: created_at, evaluation, tax_revenue, owner_debt, citizen_debt
    // Filters: company_id = colonyId; when sinceDay is not null,
    //   created_at >= economyDayStartUtc(sinceDay).toIso8601String()
    // Order: created_at ascending. Load past Supabase's row limit (1000 by
    //   default) once a colony has more than about 3 years of days.
    // Returns: List<ColonyHistoryEntry>? (ColonyHistoryEntry.fromMap), null on
    //   error.
    return null;
  }

  /// What the colony traded per day, item and partner, oldest first.
  Future<List<ColonyTradeEntry>?> fetchTrade(
    int colonyId, {
    DateTime? sinceDay,
  }) async {
    // TODO: Connect backend - SupabaseHelper.company.getColonyTrade(colonyId, since)
    // Function: rpc('get_colony_trade'), owner only
    // Params: {'p_company_id': colonyId, 'p_since': sinceDay as 'yyyy-MM-dd'
    //   (DateFormat('yyyy-MM-dd').format(sinceDay)), or null for everything}
    // Returns: the function gives one JSON list, so map each element with
    //   ColonyTradeEntry.fromMap into List<ColonyTradeEntry>?, null on error.
    return null;
  }

  /// Campaigns that ran at any time in the range, ended ones included.
  Future<List<AdCampaign>?> fetchCampaigns(
    int colonyId, {
    DateTime? sinceDay,
  }) async {
    // TODO: Connect backend - SupabaseHelper.company.fetchAdCampaignsInRange(colonyId, since)
    // Table: ad_campaigns
    // Columns: *
    // Filters: company_id = colonyId;
    //   started_at < DateTime.now().toUtc().toIso8601String();
    //   when sinceDay is not null,
    //   ends_at > economyDayStartUtc(sinceDay).toIso8601String()
    // Order: started_at ascending
    // Returns: List<AdCampaign>? (AdCampaign.fromMap), null on error.
    return null;
  }

  /// Every policy change in the range, oldest first.
  Future<List<ColonyPolicyEvent>?> fetchPolicyEvents(
    int colonyId, {
    DateTime? sinceDay,
  }) async {
    // TODO: Connect backend - SupabaseHelper.company.fetchPolicyEventsInRange(colonyId, since)
    // Table: colony_policy_events
    // Columns: *, target_colony:target_company_id(name)
    // Filters: company_id = colonyId; when sinceDay is not null,
    //   created_at >= economyDayStartUtc(sinceDay).toIso8601String()
    // Order: created_at ascending, not paged
    // Returns: List<ColonyPolicyEvent>? (ColonyPolicyEvent.fromMap), null on
    //   error.
    return null;
  }

  /// Reputation changes in the range, newest first.
  Future<List<ReputationEvent>?> fetchReputation(
    int colonyId, {
    DateTime? sinceDay,
  }) {
    return SupabaseHelper.company.getColonyReputationHistory(
      colonyId,
      since: sinceDay == null ? null : economyDayStartUtc(sinceDay),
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
}
