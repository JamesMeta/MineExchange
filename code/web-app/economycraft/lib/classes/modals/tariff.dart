/// A row of `tariffs`: an import tariff one colony places on another.
///
/// A tariff raises the price of the target colony's goods when the setting
/// colony's citizens buy them. [rate] is a fraction: 0.2 is a 20% tariff,
/// up to 3.0 (300%).
///
/// The row is loaded together with the *other* colony's name and avatar,
/// joined under the `colony` key: the target colony for tariffs you set
/// (`colony:target_company_id(id, name, avatar_url)`), or the colony that set
/// it for tariffs placed on you (`colony:company_id(id, name, avatar_url)`).
class Tariff {
  /// Lowest rate a tariff can be set to. Removing it is how to get to 0%.
  static const double minRate = 0.005;

  /// Highest rate a tariff can be set to (300%), matching the table's check.
  static const double maxRate = 3.0;

  final int id;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The colony that set the tariff.
  final int companyId;

  /// The colony whose goods are taxed.
  final int targetCompanyId;
  final double rate;

  /// The other colony in this tariff, from the joined `colony` row.
  final int otherColonyId;
  final String otherColonyName;
  final String otherColonyAvatarUrl;

  Tariff({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.companyId,
    required this.targetCompanyId,
    required this.rate,
    required this.otherColonyId,
    required this.otherColonyName,
    required this.otherColonyAvatarUrl,
  });

  factory Tariff.fromMap(Map<String, dynamic> map) {
    final colony = map['colony'] as Map<String, dynamic>? ?? const {};
    return Tariff(
      id: _toInt(map['id']) ?? 0,
      createdAt: _toDate(map['created_at']),
      updatedAt: _toDate(map['updated_at']),
      companyId: _toInt(map['company_id']) ?? 0,
      targetCompanyId: _toInt(map['target_company_id']) ?? 0,
      rate: (map['rate'] as num?)?.toDouble() ?? 0,
      otherColonyId: _toInt(colony['id']) ?? 0,
      otherColonyName: colony['name']?.toString() ?? 'Unknown colony',
      otherColonyAvatarUrl: colony['avatar_url']?.toString() ?? '',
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
