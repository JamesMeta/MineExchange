import 'package:economycraft/classes/ad_campaign_tier.dart';

/// A row of `ad_campaigns`: an advertisement campaign a colony bought.
class AdCampaign {
  /// The most campaigns, of any size, a colony can have running at once.
  static const int maxOverlapping = 3;

  final int id;
  final DateTime createdAt;
  final int companyId;

  /// Null if the stored tier is one the app doesn't know.
  final AdCampaignTier? tier;
  final DateTime startedAt;
  final DateTime endsAt;
  final double cost;
  final int populationAtPurchase;
  final double visibilityFactor;

  AdCampaign({
    required this.id,
    required this.createdAt,
    required this.companyId,
    required this.tier,
    required this.startedAt,
    required this.endsAt,
    required this.cost,
    required this.populationAtPurchase,
    required this.visibilityFactor,
  });

  /// Bought, but its start date hasn't arrived yet.
  bool get isScheduled => DateTime.now().isBefore(startedAt);

  /// Running right now.
  bool get isRunning {
    final now = DateTime.now();
    return !now.isBefore(startedAt) && now.isBefore(endsAt);
  }

  /// Whole days left until it ends, counting a part day as a day.
  int get daysRemaining {
    final hoursLeft = endsAt.difference(DateTime.now()).inHours;
    return hoursLeft <= 0 ? 0 : (hoursLeft / 24).ceil();
  }

  int get durationDays => (endsAt.difference(startedAt).inHours / 24).round();

  /// The most of [campaigns] running at the same moment anywhere between
  /// [start] and [end]. Back-to-back campaigns (one ends as the next starts)
  /// don't overlap.
  static int peakOverlap(
    Iterable<AdCampaign> campaigns,
    DateTime start,
    DateTime end,
  ) {
    // +1 where a campaign starts and -1 where it ends, clipped to the range.
    final changes = <(DateTime, int)>[
      for (final campaign in campaigns)
        if (campaign.startedAt.isBefore(end) &&
            campaign.endsAt.isAfter(start)) ...[
          (campaign.startedAt.isBefore(start) ? start : campaign.startedAt, 1),
          (campaign.endsAt.isAfter(end) ? end : campaign.endsAt, -1),
        ],
    ];
    // At the same moment, count endings before starts.
    changes.sort((a, b) {
      final byTime = a.$1.compareTo(b.$1);
      return byTime != 0 ? byTime : a.$2.compareTo(b.$2);
    });

    var running = 0;
    var peak = 0;
    for (final (_, change) in changes) {
      running += change;
      if (running > peak) peak = running;
    }
    return peak;
  }

  factory AdCampaign.fromMap(Map<String, dynamic> map) {
    return AdCampaign(
      id: _toInt(map['id']) ?? 0,
      createdAt: _toDate(map['created_at']),
      companyId: _toInt(map['company_id']) ?? 0,
      tier: AdCampaignTier.fromDbValue(map['tier']?.toString()),
      startedAt: _toDate(map['started_at']),
      endsAt: _toDate(map['ends_at']),
      cost: (map['cost'] as num?)?.toDouble() ?? 0,
      populationAtPurchase: _toInt(map['population_at_purchase']) ?? 0,
      visibilityFactor: (map['visibility_factor'] as num?)?.toDouble() ?? 1,
    );
  }

  static int? _toInt(Object? value) {
    return value is int ? value : int.tryParse(value?.toString() ?? '');
  }

  static DateTime _toDate(Object? value) {
    return DateTime.tryParse(value?.toString() ?? '')?.toLocal() ??
        DateTime.now();
  }
}
