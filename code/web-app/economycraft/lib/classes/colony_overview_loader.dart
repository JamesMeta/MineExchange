import 'package:economycraft/classes/colony_economy_loader.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/services/supabase_helper.dart';

/// Everything the Economy tab loads, plus what only the Overview tab shows.
class ColonyOverviewLoader extends ColonyEconomyLoader {
  const ColonyOverviewLoader();

  /// The signed-in owner's colony with its current figures, or null if it
  /// could not be loaded.
  Future<Company?> fetchColony() async {
    final owned = await SupabaseHelper.company.getUsersColony();
    return owned?.colony;
  }

  /// Tariffs this colony places on others.
  Future<List<Tariff>?> fetchTariffsSet(int colonyId) {
    return SupabaseHelper.company.fetchTariffsSetByColony(colonyId);
  }

  /// Tariffs other colonies place on this one.
  Future<List<Tariff>?> fetchTariffsOnColony(int colonyId) {
    return SupabaseHelper.company.fetchTariffsOnColony(colonyId);
  }

  /// Campaigns that are running or scheduled, soonest-ending first.
  Future<List<AdCampaign>?> fetchCurrentCampaigns(int colonyId) {
    return SupabaseHelper.company.fetchAdCampaignsForColonyId(colonyId);
  }

  /// The latest tax rate change. Empty if the rate was never changed.
  Future<List<ColonyPolicyEvent>?> fetchLastTaxChange(int colonyId) {
    return SupabaseHelper.company.fetchPolicyEvents(
      colonyId: colonyId,
      offset: 0,
      limit: 1,
      types: const [PolicyEventType.taxRate],
    );
  }
}
