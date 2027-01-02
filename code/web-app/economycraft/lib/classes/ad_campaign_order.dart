import 'package:economycraft/classes/ad_campaign_tier.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';

/// What happened when the owner tried to launch a campaign.
enum CampaignLaunchResult {
  launched,
  insufficientFunds,

  /// Some of its days already have [AdCampaign.maxOverlapping] campaigns.
  tooManyOverlapping,

  /// The price is no longer the one the owner was shown.
  priceChanged,

  /// Nothing was booked or charged.
  failed,

  /// The reply was lost, so the campaign may or may not have been booked.
  unconfirmed,
}

/// A campaign the owner has priced and is about to buy: the tier, the dates
/// and every figure that went into the price, so the planner and
/// the confirmation show the same numbers. The database works out the price
/// again and refuses if it differs.
class AdCampaignOrder {
  final AdCampaignTier tier;

  /// Local midnight of the first day.
  final DateTime startDate;

  /// Local midnight of the end date; the campaign stops when it arrives.
  final DateTime endDate;
  final int population;
  final double costMultiplier;

  AdCampaignOrder({
    required this.tier,
    required DateTime startDate,
    required DateTime endDate,
    required this.population,
    required this.costMultiplier,
  }) : startDate = _dateOnly(startDate),
       endDate = _dateOnly(endDate);

  /// Days between the start and end dates. Counted on UTC calendar dates so
  /// a daylight-saving change can't make a day 23 or 25 hours long.
  int get days {
    final start = DateTime.utc(startDate.year, startDate.month, startDate.day);
    final end = DateTime.utc(endDate.year, endDate.month, endDate.day);
    return end.difference(start).inDays;
  }

  /// The tier's base price per day, with inflation already applied.
  double get baseDailyCost => tier.adjustedBaseDailyCost(costMultiplier);

  double get populationFactor => AdCampaignTier.populationFactor(population);

  double get dailyCost =>
      tier.dailyCost(population: population, costMultiplier: costMultiplier);

  double get totalCost => dailyCost * days;

  /// The part of [totalCost] that comes from the population surcharge.
  double get populationSurchargeTotal => (dailyCost - baseDailyCost) * days;

  /// Whether adding this campaign would put more than
  /// [AdCampaign.maxOverlapping] campaigns on any of its days.
  bool exceedsOverlapLimit(Iterable<AdCampaign> bookedCampaigns) {
    return AdCampaign.peakOverlap(bookedCampaigns, startDate, endDate) >=
        AdCampaign.maxOverlapping;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
