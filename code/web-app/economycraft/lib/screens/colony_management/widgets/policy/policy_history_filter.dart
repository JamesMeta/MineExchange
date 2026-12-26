import 'package:economycraft/classes/modals/colony_policy_event.dart';

/// The filter chips on the policy history, each standing for a group of
/// event types.
enum PolicyHistoryFilter {
  all('All', null),
  tax('Tax', [PolicyEventType.taxRate]),
  tariffs('Tariffs', [
    PolicyEventType.tariffSet,
    PolicyEventType.tariffChanged,
    PolicyEventType.tariffRemoved,
  ]),
  campaigns('Campaigns', [
    PolicyEventType.adCampaignMinor,
    PolicyEventType.adCampaignMedium,
    PolicyEventType.adCampaignMajor,
  ]),
  citizens('Citizens', [PolicyEventType.citizenDebtReduced]);

  final String label;

  /// The event types shown, or null for every type.
  final List<PolicyEventType>? eventTypes;

  const PolicyHistoryFilter(this.label, this.eventTypes);
}
