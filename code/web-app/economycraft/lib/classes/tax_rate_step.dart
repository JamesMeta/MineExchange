import 'package:economycraft/classes/modals/colony_policy_event.dart';

/// The colony's tax rate from [since] until the next step.
class TaxRateStep {
  final DateTime since;
  final double rate;

  const TaxRateStep(this.since, this.rate);

  /// Works out the rate between [start] and [end] from the policy changes in
  /// that time. Ends on [currentRate], so the line reaches [end].
  static List<TaxRateStep> fromEvents(
    List<ColonyPolicyEvent> events, {
    required double currentRate,
    required DateTime start,
    required DateTime end,
  }) {
    final changes =
        events
            .where(
              (event) =>
                  event.eventType == PolicyEventType.taxRate &&
                  event.newNumber != null &&
                  event.createdAt.isAfter(start) &&
                  event.createdAt.isBefore(end),
            )
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final startingRate =
        changes.isEmpty ? currentRate : changes.first.oldNumber ?? currentRate;
    return [
      TaxRateStep(start, startingRate),
      for (final change in changes)
        TaxRateStep(change.createdAt.toLocal(), change.newNumber!),
      TaxRateStep(end, currentRate),
    ];
  }
}
