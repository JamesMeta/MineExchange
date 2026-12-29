import 'package:intl/intl.dart';

/// What kind of policy change a colony made, matching
/// `colony_policy_events.event_type`.
enum PolicyEventType {
  /// The colony's tax rate changed. Values are fractions (0.05 = 5%).
  taxRate('tax_rate', 'Tax rate changed'),

  /// A new tariff was placed on another colony. Only [ColonyPolicyEvent.newValue]
  /// is set.
  tariffSet('tariff_set', 'Tariff set'),

  /// An existing tariff on another colony changed.
  tariffChanged('tariff_changed', 'Tariff changed'),

  /// A tariff on another colony was lifted. Only [ColonyPolicyEvent.oldValue]
  /// is set.
  tariffRemoved('tariff_removed', 'Tariff removed'),

  adCampaignMinor('ad_campaign_minor', 'Minor ad campaign'),
  adCampaignMedium('ad_campaign_medium', 'Medium ad campaign'),
  adCampaignMajor('ad_campaign_major', 'Major ad campaign'),

  /// The owner paid towards, or took over, a citizen's debt.
  citizenDebtReduced('citizen_debt_reduced', 'Citizen debt reduced'),

  /// An `event_type` the app doesn't know yet. Never written.
  unknown('unknown', 'Policy change');

  /// The value stored in `colony_policy_events.event_type`.
  final String dbValue;
  final String label;

  const PolicyEventType(this.dbValue, this.label);

  static PolicyEventType fromDbValue(String? value) {
    return PolicyEventType.values.firstWhere(
      (type) => type.dbValue == value,
      orElse: () => PolicyEventType.unknown,
    );
  }

  /// Tariff events name the colony the tariff is on in
  /// [ColonyPolicyEvent.targetCompanyId].
  bool get isTariff =>
      this == tariffSet || this == tariffChanged || this == tariffRemoved;

  bool get isAdCampaign =>
      this == adCampaignMinor ||
      this == adCampaignMedium ||
      this == adCampaignMajor;
}

/// A row of `colony_policy_events`: one policy change a colony owner made,
/// shown in the Policy history and as markers on the Economy charts.
class ColonyPolicyEvent {
  static final _percentFormat = NumberFormat.decimalPercentPattern(
    decimalDigits: 1,
  );
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  final int id;
  final DateTime createdAt;

  /// The colony that made the change.
  final int companyId;
  final PolicyEventType eventType;

  /// The value before the change, or null when something was created.
  final String? oldValue;

  /// The value after the change, or null when something was removed.
  final String? newValue;

  /// The other colony involved, for tariff events only.
  final int? targetCompanyId;

  /// [targetCompanyId]'s name, when the row was loaded with the joined
  /// `target_colony:target_company_id(name)`.
  final String? targetColonyName;

  ColonyPolicyEvent({
    required this.id,
    required this.createdAt,
    required this.companyId,
    required this.eventType,
    this.oldValue,
    this.newValue,
    this.targetCompanyId,
    this.targetColonyName,
  });

  /// [oldValue] as a number, or null if it isn't one.
  double? get oldNumber => double.tryParse(oldValue ?? '');

  /// [newValue] as a number, or null if it isn't one.
  double? get newNumber => double.tryParse(newValue ?? '');

  /// The change as a sentence, e.g. 'Tax rate changed from 5.0% to 8.0%'.
  String get description {
    final oldRate = _percent(oldNumber);
    final newRate = _percent(newNumber);
    final colonyName = targetColonyName ?? 'another colony';

    return switch (eventType) {
      PolicyEventType.taxRate => 'Tax rate changed from $oldRate to $newRate',
      PolicyEventType.tariffSet => 'Tariff of $newRate placed on $colonyName',
      PolicyEventType.tariffChanged =>
        'Tariff on $colonyName changed from $oldRate to $newRate',
      PolicyEventType.tariffRemoved =>
        'Tariff of $oldRate on $colonyName removed',
      PolicyEventType.adCampaignMinor ||
      PolicyEventType.adCampaignMedium ||
      PolicyEventType.adCampaignMajor =>
        '${eventType.label} launched for ${_money(newNumber)}',
      PolicyEventType.citizenDebtReduced =>
        'Citizen debt reduced from ${_money(oldNumber)} to '
            '${_money(newNumber)}',
      PolicyEventType.unknown => eventType.label,
    };
  }

  static String _percent(double? rate) =>
      rate == null ? '?' : _percentFormat.format(rate);

  static String _money(double? amount) =>
      amount == null ? '?' : _currencyFormat.format(amount);

  factory ColonyPolicyEvent.fromMap(Map<String, dynamic> map) {
    return ColonyPolicyEvent(
      id: _toInt(map['id']) ?? 0,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      companyId: _toInt(map['company_id']) ?? 0,
      eventType: PolicyEventType.fromDbValue(map['event_type']?.toString()),
      oldValue: map['old_value']?.toString(),
      newValue: map['new_value']?.toString(),
      targetCompanyId: _toInt(map['target_company_id']),
      targetColonyName:
          (map['target_colony'] as Map<String, dynamic>?)?['name']?.toString(),
    );
  }

  /// The columns to insert for a new event. `id` and `created_at` are filled
  /// in by the database.
  static Map<String, dynamic> toInsertMap({
    required int companyId,
    required PolicyEventType eventType,
    Object? oldValue,
    Object? newValue,
    int? targetCompanyId,
  }) {
    assert(
      eventType != PolicyEventType.unknown,
      'Unknown policy events are never written',
    );
    assert(
      !eventType.isTariff || targetCompanyId != null,
      'Tariff events need the colony the tariff is on',
    );
    return {
      'company_id': companyId,
      'event_type': eventType.dbValue,
      'old_value': oldValue?.toString(),
      'new_value': newValue?.toString(),
      'target_company_id': targetCompanyId,
    };
  }

  static int? _toInt(Object? value) {
    return value is int ? value : int.tryParse(value?.toString() ?? '');
  }
}
