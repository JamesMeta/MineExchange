import 'package:economycraft/classes/colony_debt_summary.dart';
import 'package:economycraft/classes/colony_gdp_change.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/classes/modals/tariff.dart';

/// How serious an alert is, most serious first.
enum AlertSeverity { critical, warning, notice }

/// Where the owner can act on an alert.
enum AlertDestination {
  loans('View loans'),
  citizens('View citizens'),
  economy('View economy'),
  policy('View policy'),
  marketing('View marketing');

  final String buttonLabel;

  const AlertDestination(this.buttonLabel);
}

/// Something about the colony the owner should look at. Alerts are worked out
/// from current data, so each one goes away once its cause is fixed.
class ColonyAlert {
  /// How far back the reputation and tariff alerts look.
  static const Duration _recentPeriod = Duration(days: 7);
  static const int _reputationDropLimit = 5;
  static const double _gdpFallLimit = 0.20;

  /// How long before a payment is due or a campaign ends to warn about it.
  static const Duration _upcomingPeriod = Duration(days: 2);

  final AlertSeverity severity;
  final String message;
  final AlertDestination destination;

  const ColonyAlert({
    required this.severity,
    required this.message,
    required this.destination,
  });

  // ── Loans ──────────────────────────────────────────────────────────────────

  /// Payments the owner missed, and pledges too small for a payment due soon.
  static List<ColonyAlert> forOwnerLoans(List<Loan> loans, DateTime now) {
    final active = loans.where((loan) => !loan.isPaidOff);
    final behind = active.where((loan) => loan.missedPayments > 0).toList();
    final underfunded =
        active.where((loan) => _isPledgeTooLow(loan, now)).toList();
    final shortfall = underfunded.fold<double>(
      0,
      (total, loan) => total + loan.pledgeShortfall,
    );

    return [
      if (behind.isNotEmpty)
        ColonyAlert(
          severity: AlertSeverity.critical,
          message:
              'You are behind on ${_count(behind.length, 'loan')}, by about '
              '${_amountBehind(behind)}.',
          destination: AlertDestination.loans,
        ),
      if (underfunded.isNotEmpty)
        ColonyAlert(
          severity: AlertSeverity.critical,
          message:
              'Your pledge is about ${formatWholeCurrency(shortfall)} short '
              'on ${_count(underfunded.length, 'loan payment')} due within '
              '${_upcomingPeriod.inDays} days.',
          destination: AlertDestination.loans,
        ),
    ];
  }

  /// Auto-pay takes the full installment, so those loans don't need a pledge.
  static bool _isPledgeTooLow(Loan loan, DateTime now) {
    final dueDate = DateTime.tryParse(loan.nextPaymentDue);
    return !loan.autoPay &&
        loan.pledgeShortfall >= 1 &&
        dueDate != null &&
        dueDate.isBefore(now.add(_upcomingPeriod));
  }

  /// Citizens other than the owner who missed a payment, as one alert.
  static List<ColonyAlert> forCitizens(
    List<ColonyCitizen> citizens, {
    required int ownerId,
  }) {
    final behind = [
      for (final citizen in citizens)
        if (citizen.player.id != ownerId && citizen.isBehindOnPayments) citizen,
    ];
    if (behind.isEmpty) return const [];

    final loans = behind.expand((citizen) => citizen.activeLoans);
    return [
      ColonyAlert(
        severity: AlertSeverity.warning,
        message:
            '${_count(behind.length, 'citizen')} behind on loan payments, by '
            'about ${_amountBehind(loans)}.',
        destination: AlertDestination.citizens,
      ),
    ];
  }

  static String _amountBehind(Iterable<Loan> loans) {
    return formatWholeCurrency(ColonyDebtSummary.fromLoans(loans).amountBehind);
  }

  // ── Economy ────────────────────────────────────────────────────────────────

  static List<ColonyAlert> forReputation(
    List<ReputationEvent> events,
    DateTime now,
  ) {
    final changeByCategory = <ReputationCategory, int>{};
    for (final event in events) {
      if (event.createdAt.isBefore(now.subtract(_recentPeriod))) continue;
      changeByCategory.update(
        event.category,
        (change) => change + event.delta,
        ifAbsent: () => event.delta,
      );
    }
    final change = changeByCategory.values.fold(0, (total, c) => total + c);
    if (change > -_reputationDropLimit) return const [];

    final worst = changeByCategory.entries.reduce(
      (a, b) => b.value < a.value ? b : a,
    );
    return [
      ColonyAlert(
        severity: AlertSeverity.warning,
        message:
            'Reputation fell by ${-change} in the last '
            '${_recentPeriod.inDays} days. Biggest cause: '
            '${worst.key.label.toLowerCase()} (${worst.value}).',
        destination: AlertDestination.economy,
      ),
    ];
  }

  static List<ColonyAlert> forGdp(List<ColonyHistoryEntry> history) {
    final change = ColonyGdpChange.fromHistory(history);
    final fraction = change?.fraction;
    if (change == null || fraction == null || fraction > -_gdpFallLimit) {
      return const [];
    }
    return [
      ColonyAlert(
        severity: AlertSeverity.warning,
        message:
            'GDP fell ${formatRatePercent(-fraction)} in a week, from '
            '${formatWholeCurrency(change.previous)} to '
            '${formatWholeCurrency(change.current)}.',
        destination: AlertDestination.economy,
      ),
    ];
  }

  // ── Policy and marketing ───────────────────────────────────────────────────

  /// Tariffs placed on this colony or changed recently. The old rate isn't
  /// stored, so a change can't be called a raise or a cut.
  static List<ColonyAlert> forTariffsOnColony(
    List<Tariff> tariffs,
    DateTime now,
  ) {
    final since = now.subtract(_recentPeriod);
    return [
      for (final tariff in tariffs)
        if (tariff.createdAt.isAfter(since))
          ColonyAlert(
            severity: AlertSeverity.warning,
            message:
                '${tariff.otherColonyName} placed a '
                '${formatRatePercent(tariff.rate)} tariff on your colony.',
            destination: AlertDestination.policy,
          )
        else if (tariff.updatedAt.isAfter(since))
          ColonyAlert(
            severity: AlertSeverity.warning,
            message:
                '${tariff.otherColonyName} changed its tariff on your colony '
                'to ${formatRatePercent(tariff.rate)}.',
            destination: AlertDestination.policy,
          ),
    ];
  }

  static List<ColonyAlert> forCampaigns(
    List<AdCampaign> campaigns,
    DateTime now,
  ) {
    return [
      for (final campaign in campaigns)
        if (!campaign.startedAt.isAfter(now) &&
            campaign.endsAt.isAfter(now) &&
            campaign.endsAt.isBefore(now.add(_upcomingPeriod)))
          ColonyAlert(
            severity: AlertSeverity.notice,
            message:
                'Your ${campaign.tier?.label.toLowerCase() ?? 'campaign'} '
                'ends ${formatShortDate(campaign.endsAt)}.',
            destination: AlertDestination.marketing,
          ),
    ];
  }

  static String _count(int count, String noun) {
    return count == 1 ? '1 $noun' : '$count ${noun}s';
  }
}

/// The result of checking a colony for alerts.
class ColonyAlertReport {
  /// Most serious first.
  final List<ColonyAlert> alerts;

  /// What could not be checked because its data didn't load.
  final List<String> failedChecks;

  const ColonyAlertReport._(this.alerts, this.failedChecks);

  /// Checks everything that loaded; anything null counts as a failed check.
  factory ColonyAlertReport.from({
    required int ownerId,
    required List<Loan>? ownerLoans,
    required List<ColonyCitizen>? citizens,
    required List<ReputationEvent>? reputation,
    required List<ColonyHistoryEntry>? history,
    required List<Tariff>? tariffsOnColony,
    required List<AdCampaign>? campaigns,
  }) {
    final now = DateTime.now();
    final alerts = [
      if (ownerLoans != null) ...ColonyAlert.forOwnerLoans(ownerLoans, now),
      if (citizens != null)
        ...ColonyAlert.forCitizens(citizens, ownerId: ownerId),
      if (reputation != null) ...ColonyAlert.forReputation(reputation, now),
      if (history != null) ...ColonyAlert.forGdp(history),
      if (tariffsOnColony != null)
        ...ColonyAlert.forTariffsOnColony(tariffsOnColony, now),
      if (campaigns != null) ...ColonyAlert.forCampaigns(campaigns, now),
    ];
    return ColonyAlertReport._(
      [
        for (final severity in AlertSeverity.values)
          ...alerts.where((alert) => alert.severity == severity),
      ],
      [
        if (ownerLoans == null) 'your loans',
        if (citizens == null) 'citizens',
        if (reputation == null) 'reputation',
        if (history == null) 'GDP',
        if (tariffsOnColony == null) 'tariffs',
        if (campaigns == null) 'campaigns',
      ],
    );
  }
}
