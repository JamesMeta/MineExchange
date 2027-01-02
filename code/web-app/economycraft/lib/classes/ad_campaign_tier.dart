import 'dart:math';

import 'package:flutter/material.dart';

/// The three advertisement campaign sizes a colony can buy, and how they are
/// priced.
///
/// Costs and visibility boosts are placeholders until they are balanced.
/// The price of a day of advertising is:
///
/// `baseDailyCost × costMultiplier × populationFactor`
///
/// where `costMultiplier` is the economy-wide inflation tracker from
/// `economy_metrics` and [populationFactor] adds 10% per citizen above 5.
/// The UI never shows the multiplier on its own: tier cards show the full
/// [dailyCost], and only the population surcharge is broken out.
///
/// `launch_ad_campaign` in `schema/functions/atomic_actions.sql` works out the
/// same price before charging, so change both together.
enum AdCampaignTier {
  minor(
    dbValue: 'minor',
    label: 'Minor campaign',
    icon: Icons.campaign_outlined,
    baseDailyCost: 25,
    visibilityFactor: 1.10,
    reputationBonus: 0,
    description:
        'Posters around town. AI buyers notice your colony\'s listings a '
        'little more often.',
  ),
  medium(
    dbValue: 'medium',
    label: 'Medium campaign',
    icon: Icons.record_voice_over_outlined,
    baseDailyCost: 75,
    visibilityFactor: 1.25,
    reputationBonus: 0.10,
    description:
        'A steady push across the server. AI buyers pick your colony\'s '
        'listings noticeably more often.',
  ),
  major(
    dbValue: 'major',
    label: 'Major campaign',
    icon: Icons.auto_awesome_outlined,
    baseDailyCost: 200,
    visibilityFactor: 1.50,
    reputationBonus: 0.15,
    description:
        'Your colony is the talk of the server. AI buyers favour your '
        'colony\'s listings strongly while it runs.',
  );

  /// Citizens included in the base price; each one above this adds
  /// [_surchargePerCitizen].
  static const int _includedCitizens = 5;
  static const double _surchargePerCitizen = 0.10;

  /// The value stored in `ad_campaigns.tier`.
  final String dbValue;
  final String label;
  final IconData icon;

  /// Placeholder cost of one day before inflation and population are
  /// applied.
  final double baseDailyCost;

  /// Written to `ad_campaigns.visibility_factor`. 1.25 means listings are
  /// 25% more visible to AI buyers.
  final double visibilityFactor;

  /// Extra reputation the colony earns while the campaign runs, as a
  /// fraction: 0.10 means +10%. 0 for tiers without a bonus. Shown on the
  /// card only for now; nothing applies it yet.
  final double reputationBonus;

  /// What the campaign does once it is running, shown on its card.
  final String description;

  const AdCampaignTier({
    required this.dbValue,
    required this.label,
    required this.icon,
    required this.baseDailyCost,
    required this.visibilityFactor,
    required this.reputationBonus,
    required this.description,
  });

  /// The tier stored as [value], or null if the app doesn't know it.
  static AdCampaignTier? fromDbValue(String? value) {
    for (final tier in values) {
      if (tier.dbValue == value) return tier;
    }
    return null;
  }

  /// How much a colony of [population] pays relative to one of 5 or fewer:
  /// 1.0 up to 5 citizens, then 10% more per citizen (45 citizens = 5.0).
  static double populationFactor(int population) {
    final extraCitizens = max(0, population - _includedCitizens);
    return 1 + _surchargePerCitizen * extraCitizens;
  }

  /// The visibility boost as a percentage, e.g. 25 for 1.25.
  int get visibilityBoostPercent => ((visibilityFactor - 1) * 100).round();

  /// The reputation bonus as a percentage, e.g. 10 for 0.10.
  int get reputationBonusPercent => (reputationBonus * 100).round();

  /// What one day of this campaign costs for a colony of [population].
  double dailyCost({required int population, required double costMultiplier}) {
    return adjustedBaseDailyCost(costMultiplier) * populationFactor(population);
  }

  /// The price per day after inflation, before the population surcharge.
  /// Used to work out how much of a total the surcharge is.
  double adjustedBaseDailyCost(double costMultiplier) {
    return baseDailyCost * costMultiplier;
  }
}
